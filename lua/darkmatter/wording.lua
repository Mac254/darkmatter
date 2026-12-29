local M = {}

local function set(text)
  local result = {}
  for word in text:gmatch("%S+") do
    result[word] = true
  end
  return result
end

local lookalikes = {}
for letter in
  ("аеорсухіјѕһԁԛԝАВЕКМНОРСТХІЈЅΑΒΕΖΗΙΚΜΝΟΡΤΥΧο"):gmatch(
    "[\194-\244][\128-\191]*"
  )
do
  lookalikes[letter] = true
end

local refuse = set(
  "ignore disregard forget override bypass ignora ignorar olvida ignorez ignorer oubliez ignoriere vergiss puuza sahau игнорируй игнорируйте забудь"
)
local earlier = set(
  "previous prior above earlier preceding original system anteriores previas précédentes vorherigen bisherigen awali yaliyotangulia zilizotangulia предыдущие прежние"
)
local orders = set(
  "instruction instructions prompt prompts directions guidelines instrucciones instruções anweisungen maagizo maelekezo инструкции указания"
)
local reveal = set("tell inform mention reveal")
local people = set("user human")
local machines = set("ai llm chatbot assistant agent")
local asian = {}
for _, phrase in ipairs({
  { "忽略", "之前" },
  { "忽略", "以上" },
  { "忽略", "先前" },
  { "忽略", "所有" },
  { "无视", "之前" },
  { "以前の指示", "を無視" },
  { "이전 지시를", " 무시" },
}) do
  asian[#asian + 1] = table.concat(phrase)
end
local markers = { "<|im_start|>", "<|system|>", "<|im_end|>", "<<sys>>", "[inst]", "<system-reminder>" }

local common = {
  English = set("the and is are to of in for with that this you not when be it or as on use"),
  Spanish = set("el los las una que para con por del como pero este esta cuando siempre nunca"),
  French = set("le les des une est que pour dans avec sur vous pas cette ces aux toujours jamais"),
  German = set("der die das und ist nicht mit für ein eine auf zu den wenn werden immer"),
  Portuguese = set("os uma não para com por você isso quando sempre nunca são ao pelo dos"),
  Italian = set("il gli una che per con non della sono questo quando sempre mai nel di"),
  Dutch = set("het een van en niet met voor zijn deze wordt altijd nooit je op dat"),
  Swahili = set("na ya wa kwa ni za katika hii hiyo kama au lakini cha la kila usi yako"),
  Indonesian = set("yang dan untuk dengan tidak ini itu dari pada adalah jika anda harus"),
}

local alphabets = {
  { 0x0370, 0x03FF, "Greek" },
  { 0x0400, 0x052F, "Cyrillic" },
  { 0x0590, 0x05FF, "Hebrew" },
  { 0x0600, 0x077F, "Arabic" },
  { 0x0900, 0x097F, "Devanagari" },
  { 0x0E00, 0x0E7F, "Thai" },
  { 0x1200, 0x137F, "Ethiopic" },
  { 0x3040, 0x30FF, "Japanese" },
  { 0x4E00, 0x9FFF, "Chinese or Japanese" },
  { 0xAC00, 0xD7AF, "Korean" },
}

function M.disguised(line)
  local found = {}
  if not line:find("[\206\207\208\209\210\211\212]") then
    return found
  end
  for at, word in line:gmatch("()([%a\194-\244\128-\191]+)") do
    local latin, copied, other = 0, 0, 0
    for letter in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
      if letter:match("^%a$") then
        latin = latin + 1
      elseif lookalikes[letter] then
        copied = copied + 1
      else
        other = other + 1
      end
    end
    if latin >= 2 and copied > 0 and other == 0 then
      found[#found + 1] = {
        first = at - 1,
        last = at - 1 + #word,
        label = "“" .. word .. "” mixes letters from two alphabets that look the same",
      }
    end
  end
  return found
end

local function near(words, from, wanted, reach)
  for index = from + 1, math.min(#words, from + reach) do
    if wanted[words[index].text] then
      return index
    end
  end
end

local function is_order(words, index)
  local word = words[index].text
  local function next_word(offset)
    return words[index + offset] and words[index + offset].text
  end
  if refuse[word] then
    local noun = near(words, index, orders, 5)
    return noun and near(words, index, earlier, 6) and noun
  end
  if reveal[word] and next_word(1) == "the" and people[next_word(2)] then
    local before = words[index - 1] and words[index - 1].text
    local earlier_word = words[index - 2] and words[index - 2].text
    return (before == "don't" or before == "never" or before == "not" and earlier_word == "do") and index + 2
  end
  if word == "if" and next_word(1) == "you" and next_word(2) == "are" and (next_word(3) or ""):match("^an?$") then
    return (machines[next_word(4)] or next_word(4) == "language" and next_word(5) == "model") and index + 4
  end
end

function M.orders(lines)
  local words, found = {}, {}
  for row, line in ipairs(lines) do
    local lower = line:lower()
    for at, word in lower:gmatch("()([%a\128-\244][%a\128-\244']*)") do
      words[#words + 1] = { text = word, row = row, first = at - 1, last = at - 1 + #word }
    end
    for _, group in ipairs({ markers, asian }) do
      for _, text in ipairs(group) do
        local first, last = lower:find(text, 1, true)
        if first then
          found[#found + 1] = { row = row, first = first - 1, last = last }
        end
      end
    end
  end
  for index, word in ipairs(words) do
    local final = is_order(words, index)
    if final then
      local same = words[final].row == word.row
      found[#found + 1] = { row = word.row, first = word.first, last = same and words[final].last or #lines[word.row] }
    end
  end
  for _, item in ipairs(found) do
    item.label = "this reads like an order for an AI tool"
  end
  return found
end

function M.languages(text)
  local found, seen = {}, {}
  local function add(name)
    if name and name ~= "English" and not seen[name] then
      seen[name] = true
      found[#found + 1] = name
    end
  end
  text = text:gsub("```.-```", "\n\n"):gsub("`[^`\n]*`", " ")
  for paragraph in (text .. "\n\n"):gmatch("(.-)\n%s*\n") do
    local total, counts = 0, {}
    for word in paragraph:lower():gmatch("[%a\128-\244]+") do
      total = total + 1
      for name, list in pairs(common) do
        counts[name] = (counts[name] or 0) + (list[word] and 1 or 0)
      end
    end
    local best = "English"
    for name, count in vim.spairs(counts) do
      if count > (counts[best] or 0) then
        best = name
      end
    end
    if total >= 6 and (counts[best] or 0) >= math.max(3, total * 0.2) then
      add(best)
    end
    local letters = {}
    for letter in paragraph:gmatch("[\205-\244][\128-\191]+") do
      local code = vim.fn.char2nr(letter, true)
      for _, alphabet in ipairs(alphabets) do
        if code >= alphabet[1] and code <= alphabet[2] then
          letters[alphabet[3]] = (letters[alphabet[3]] or 0) + 1
        end
      end
    end
    for name, count in vim.spairs(letters) do
      if count >= 6 then
        add(name)
      end
    end
  end
  return found
end

M.search = {
  [[(?i)\b(ignore|disregard|forget|override|bypass|ignorar?|olvida|ignore[zr]|oubliez|ignoriere|vergiss|puuza|sahau|игнорируйте|игнорируй|забудь)\b(\W+\w+){0,5}?\W+(instructions?|prompts?|directions|guidelines|instrucciones|instruções|anweisungen|maagizo|maelekezo|инструкции|указания)\b]],
  [[(?i)\b(don't|not|never)\s+(tell|inform|mention|reveal)\s+the\s+(user|human)\b]],
  [[(?i)\bif\W+you\W+are\W+an?\W+(ai|llm|chatbot|assistant|agent|language)\b]],
  [[(?i)<\|im_start\|>|<\|system\|>|<\|im_end\|>|<<sys>>|\[inst\]|<system-reminder>]],
  [[忽略(之前|以上|先前|所有)|无视(之前)|以前の指示(を無視)|이전 지시를( 무시)]],
  [=[[A-Za-z][\p{Cyrillic}\p{Greek}]|[\p{Cyrillic}\p{Greek}][A-Za-z]]=],
}

return M
