use rmpv::Value;
use serde::Serialize;

#[derive(Serialize, Clone, Debug, PartialEq)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum Event {
    GridResize { grid: u64, width: u64, height: u64 },
    GridClear { grid: u64 },
    GridDestroy { grid: u64 },
    GridCursorGoto { grid: u64, row: u64, col: u64 },
    GridScroll { grid: u64, top: u64, bot: u64, left: u64, right: u64, rows: i64 },
    GridLine { grid: u64, row: u64, col: u64, cells: Vec<Cell> },
    DefaultColors { fg: i64, bg: i64, sp: i64 },
    HlAttr { id: u64, attr: Attr },
    ModeInfo { enabled: bool, modes: Vec<Mode> },
    ModeChange { index: u64 },
    OptionSet { name: String, value: serde_json::Value },
    BusyStart,
    BusyStop,
    Title { title: String },
}

#[derive(Serialize, Clone, Debug, PartialEq)]
pub struct Cell(pub String, pub u64, pub u64);

#[allow(clippy::struct_excessive_bools)]
#[derive(Serialize, Clone, Debug, Default, PartialEq)]
pub struct Attr {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub fg: Option<u64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub bg: Option<u64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub sp: Option<u64>,
    pub reverse: bool,
    pub bold: bool,
    pub italic: bool,
    pub underline: bool,
    pub undercurl: bool,
    pub strikethrough: bool,
}

#[derive(Serialize, Clone, Debug, PartialEq)]
pub struct Mode {
    pub name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub shape: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub percentage: Option<u64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub attr: Option<u64>,
}

#[derive(Default)]
pub struct Parser {
    pending: Vec<Event>,
}

impl Parser {
    pub fn feed(&mut self, params: &[Value], mut on_flush: impl FnMut(Vec<Event>)) {
        for batch in params {
            let Some(items) = batch.as_array() else { continue };
            let Some((name, calls)) = items.split_first() else { continue };
            let Some(name) = name.as_str() else { continue };
            if name == "flush" {
                on_flush(std::mem::take(&mut self.pending));
                continue;
            }
            for call in calls {
                let Some(args) = call.as_array() else { continue };
                if let Some(event) = parse_call(name, args) {
                    self.pending.push(event);
                }
            }
        }
    }
}

fn uint(args: &[Value], index: usize) -> Option<u64> {
    args.get(index)?.as_u64()
}

fn int(args: &[Value], index: usize) -> Option<i64> {
    args.get(index)?.as_i64()
}

fn field<'a>(map: &'a [(Value, Value)], key: &str) -> Option<&'a Value> {
    map.iter().find(|(name, _)| name.as_str() == Some(key)).map(|(_, value)| value)
}

fn flag(map: &[(Value, Value)], key: &str) -> bool {
    field(map, key).and_then(Value::as_bool).unwrap_or(false)
}

fn to_json(value: &Value) -> serde_json::Value {
    match value {
        Value::Boolean(flag) => serde_json::Value::Bool(*flag),
        Value::Integer(number) => number
            .as_i64()
            .map(serde_json::Value::from)
            .or_else(|| number.as_u64().map(serde_json::Value::from))
            .unwrap_or(serde_json::Value::Null),
        Value::F64(number) => serde_json::Value::from(*number),
        Value::F32(number) => serde_json::Value::from(*number),
        Value::String(text) => text.as_str().map_or(serde_json::Value::Null, serde_json::Value::from),
        _ => serde_json::Value::Null,
    }
}

fn parse_attr(map: &[(Value, Value)]) -> Attr {
    Attr {
        fg: field(map, "foreground").and_then(Value::as_u64),
        bg: field(map, "background").and_then(Value::as_u64),
        sp: field(map, "special").and_then(Value::as_u64),
        reverse: flag(map, "reverse"),
        bold: flag(map, "bold"),
        italic: flag(map, "italic"),
        underline: flag(map, "underline"),
        undercurl: flag(map, "undercurl"),
        strikethrough: flag(map, "strikethrough"),
    }
}

fn parse_cells(cells: &[Value]) -> Vec<Cell> {
    let mut hl = 0;
    cells
        .iter()
        .filter_map(|cell| {
            let parts = cell.as_array()?;
            let text = parts.first()?.as_str()?.to_owned();
            if let Some(id) = parts.get(1).and_then(Value::as_u64) {
                hl = id;
            }
            let repeat = parts.get(2).and_then(Value::as_u64).unwrap_or(1);
            Some(Cell(text, hl, repeat))
        })
        .collect()
}

fn parse_mode(value: &Value) -> Option<Mode> {
    let map = value.as_map()?;
    Some(Mode {
        name: field(map, "name").and_then(Value::as_str).unwrap_or_default().to_owned(),
        shape: field(map, "cursor_shape").and_then(Value::as_str).map(str::to_owned),
        percentage: field(map, "cell_percentage").and_then(Value::as_u64),
        attr: field(map, "attr_id").and_then(Value::as_u64),
    })
}

fn parse_call(name: &str, args: &[Value]) -> Option<Event> {
    match name {
        "grid_resize" => {
            Some(Event::GridResize { grid: uint(args, 0)?, width: uint(args, 1)?, height: uint(args, 2)? })
        }
        "grid_clear" => Some(Event::GridClear { grid: uint(args, 0)? }),
        "grid_destroy" => Some(Event::GridDestroy { grid: uint(args, 0)? }),
        "grid_cursor_goto" => {
            Some(Event::GridCursorGoto { grid: uint(args, 0)?, row: uint(args, 1)?, col: uint(args, 2)? })
        }
        "grid_scroll" => Some(Event::GridScroll {
            grid: uint(args, 0)?,
            top: uint(args, 1)?,
            bot: uint(args, 2)?,
            left: uint(args, 3)?,
            right: uint(args, 4)?,
            rows: int(args, 5)?,
        }),
        "grid_line" => Some(Event::GridLine {
            grid: uint(args, 0)?,
            row: uint(args, 1)?,
            col: uint(args, 2)?,
            cells: parse_cells(args.get(3)?.as_array()?),
        }),
        "default_colors_set" => Some(Event::DefaultColors { fg: int(args, 0)?, bg: int(args, 1)?, sp: int(args, 2)? }),
        "hl_attr_define" => Some(Event::HlAttr { id: uint(args, 0)?, attr: parse_attr(args.get(1)?.as_map()?) }),
        "mode_info_set" => Some(Event::ModeInfo {
            enabled: args.first()?.as_bool()?,
            modes: args.get(1)?.as_array()?.iter().filter_map(parse_mode).collect(),
        }),
        "mode_change" => Some(Event::ModeChange { index: uint(args, 1)? }),
        "option_set" => {
            Some(Event::OptionSet { name: args.first()?.as_str()?.to_owned(), value: to_json(args.get(1)?) })
        }
        "busy_start" => Some(Event::BusyStart),
        "busy_stop" => Some(Event::BusyStop),
        "set_title" => Some(Event::Title { title: args.first()?.as_str()?.to_owned() }),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn call(name: &str, args: Vec<Value>) -> Value {
        Value::Array(vec![Value::from(name), Value::Array(args)])
    }

    #[test]
    fn batches_end_at_flush() {
        let mut parser = Parser::default();
        let mut batches = Vec::new();
        parser.feed(
            &[call("grid_clear", vec![Value::from(1)]), Value::Array(vec![Value::from("flush"), Value::Array(vec![])])],
            |events| batches.push(events),
        );
        assert_eq!(batches, vec![vec![Event::GridClear { grid: 1 }]]);
    }

    #[test]
    fn cells_inherit_the_previous_highlight() {
        let cells = Value::Array(vec![
            Value::Array(vec![Value::from("a"), Value::from(7)]),
            Value::Array(vec![Value::from("b")]),
            Value::Array(vec![Value::from(" "), Value::from(0), Value::from(4)]),
        ]);
        let event =
            parse_call("grid_line", &[Value::from(1), Value::from(2), Value::from(3), cells, Value::from(false)]);
        assert_eq!(
            event,
            Some(Event::GridLine {
                grid: 1,
                row: 2,
                col: 3,
                cells: vec![Cell("a".into(), 7, 1), Cell("b".into(), 7, 1), Cell(" ".into(), 0, 4)],
            })
        );
    }

    #[test]
    fn unknown_events_are_ignored() {
        assert_eq!(parse_call("win_viewport", &[]), None);
    }
}
