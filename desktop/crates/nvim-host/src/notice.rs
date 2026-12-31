use rmpv::Value;
use serde::Serialize;
use serde_json::{Map, Number, Value as Json};

pub const PREFIX: &str = "darkmatter_";

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Notice {
    pub name: String,
    pub payload: Json,
}

impl Notice {
    pub fn from_notification(method: &str, params: &[Value]) -> Option<Self> {
        let name = method.strip_prefix(PREFIX)?;
        if name.is_empty() {
            return None;
        }
        let payload = params.first().map_or(Json::Null, to_json);
        Some(Self { name: name.to_owned(), payload })
    }
}

pub fn to_json(value: &Value) -> Json {
    match value {
        Value::Nil | Value::Ext(..) => Json::Null,
        Value::Boolean(flag) => Json::Bool(*flag),
        Value::Integer(number) => number
            .as_i64()
            .map(Number::from)
            .or_else(|| number.as_u64().map(Number::from))
            .map_or(Json::Null, Json::Number),
        Value::F32(number) => Number::from_f64(f64::from(*number)).map_or(Json::Null, Json::Number),
        Value::F64(number) => Number::from_f64(*number).map_or(Json::Null, Json::Number),
        Value::String(text) => Json::String(
            text.as_str().map_or_else(|| String::from_utf8_lossy(text.as_bytes()).into_owned(), str::to_owned),
        ),
        Value::Binary(bytes) => Json::String(String::from_utf8_lossy(bytes).into_owned()),
        Value::Array(items) => Json::Array(items.iter().map(to_json).collect()),
        Value::Map(entries) => {
            let mut object = Map::with_capacity(entries.len());
            for (key, item) in entries {
                let key = match key {
                    Value::String(text) => text
                        .as_str()
                        .map_or_else(|| String::from_utf8_lossy(text.as_bytes()).into_owned(), str::to_owned),
                    other => to_json(other).to_string(),
                };
                object.insert(key, to_json(item));
            }
            Json::Object(object)
        }
    }
}

pub fn from_json(value: &Json) -> Value {
    match value {
        Json::Null => Value::Nil,
        Json::Bool(flag) => Value::Boolean(*flag),
        Json::Number(number) => number
            .as_i64()
            .map(Value::from)
            .or_else(|| number.as_u64().map(Value::from))
            .unwrap_or_else(|| Value::F64(number.as_f64().unwrap_or_default())),
        Json::String(text) => Value::from(text.as_str()),
        Json::Array(items) => Value::Array(items.iter().map(from_json).collect()),
        Json::Object(entries) => {
            Value::Map(entries.iter().map(|(key, item)| (Value::from(key.as_str()), from_json(item))).collect())
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn round_trips_json_values() {
        let value =
            json!({ "path": "/tmp/a.ts", "id": 4, "big": u64::MAX, "ratio": 0.5, "on": false, "list": [null, "x"] });
        assert_eq!(to_json(&from_json(&value)), value);
    }

    #[test]
    fn converts_nested_values() {
        let value = Value::Map(vec![
            (Value::from("kind"), Value::from("markdown")),
            (Value::from("line"), Value::from(12)),
            (Value::from("dark"), Value::from(true)),
            (Value::from("tags"), Value::Array(vec![Value::from(1.5), Value::Nil])),
            (Value::from(3), Value::from("three")),
        ]);
        assert_eq!(
            to_json(&value),
            json!({ "kind": "markdown", "line": 12, "dark": true, "tags": [1.5, null], "3": "three" })
        );
    }

    #[test]
    fn keeps_only_darkmatter_notifications() {
        let notice = Notice::from_notification("darkmatter_preview", &[Value::from("x")]);
        assert_eq!(notice, Some(Notice { name: "preview".into(), payload: json!("x") }));
        assert_eq!(Notice::from_notification("redraw", &[]), None);
        assert_eq!(Notice::from_notification("darkmatter_", &[]), None);
        assert_eq!(Notice::from_notification("darkmatter_ping", &[]).map(|notice| notice.payload), Some(Json::Null));
    }
}
