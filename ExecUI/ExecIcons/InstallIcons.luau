local host = "https://ltseverydayyou.github.io/uuuuuuu/ExecUI/ExecIcons/"
local dir = "ExecIcons"
local ids = {
    "3926305904",
    "3926307971",
    "3926311105",
    "11434416211",
    "11440609775",
    "11440677815",
    "11441046007",
    "11441541927",
    "11441550965",
    "11445282332",
    "11445329779",
    "11447435879",
    "11447558233",
    "11447575636",
    "11493344192",
    "11558196447",
    "11558196718",
    "11558196842",
    "11558444554",
    "11558559086",
    "11559270573",
    "11706521913",
    "11706698017",
    "11716682263",
    "11810985691",
    "11953711609",
    "11953889677",
    "13075469149",
    "13329667664",
    "13449277995",
    "14806198159",
    "14806221310",
    "14806229032",
    "14806239733",
    "14806252030",
    "14808219001",
    "14808225296",
    "14808228630",
    "14808232261",
    "14808246706",
    "14840859703",
    "14840862230",
    "14883119324",
    "14967733915",
    "15844306310",
    "15845222401",
    "15845262087",
    "15861930865",
    "15865854441",
    "15865857319",
    "15865858307",
    "15866029769",
    "15879382339",
    "15982534656",
    "15982538173",
    "138900967749432",
}
if type(isfile) ~= "function" or type(makefolder) ~= "function" or type(writefile) ~= "function" then
    error("Executor filesystem API unavailable")
end
if not isfolder(dir) then makefolder(dir) end
local saved, found, failed = 0, 0, 0
for _, id in ids do
    local path = dir .. "/" .. id .. ".png"
    if not isfile(path) then
        local ok, data = pcall(function()
            return game:HttpGet(host .. id .. ".png")
        end)
        if ok and type(data) == "string" and data:sub(1, 4) == "\137PNG" then
            local wrote = pcall(writefile, path, data)
            if wrote then saved += 1 else failed += 1 end
        else
            failed += 1
        end
    end
    if isfile(path) and type(getcustomasset) == "function" then
        local ok, uri = pcall(getcustomasset, path)
        if ok and type(uri) == "string" and uri ~= "" then
            found += 1
        end
    end
end
print("[ExecIcons] saved=" .. saved .. " loadable=" .. found .. " failed=" .. failed .. " total=" .. #ids)
return saved, found, failed
