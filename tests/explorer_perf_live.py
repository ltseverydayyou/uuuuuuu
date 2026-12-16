import argparse
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODULES = ("Explorer.luau", "Properties.luau", "Lib.luau")


def quote(source):
    n = 1
    while "]" + "=" * n + "]" in source:
        n += 1
    eq = "=" * n
    return "[" + eq + "[" + source + "]" + eq + "]"


def source(path, ref):
    if ref:
        return subprocess.check_output(
            ["git", "show", f"{ref}:{path}"], cwd=ROOT
        ).decode("utf-8").replace("\r\n", "\n")
    return (ROOT / path).read_text(encoding="utf-8")


def bundle(ref, output, test):
    loader = source("DexPlusBackup.luau", ref)
    modules = []
    for name in MODULES:
        path = f"DexPlusModules/{name}"
        code = source(path, ref)
        if test and name == "Explorer.luau":
            marker = "\treturn Explorer\nend\n"
            assert marker in code
            code = code.replace(
                marker,
                "\tExplorer.__PerfState = function() return tree,scrollV,scrollH,searchResults end\n" + marker,
                1,
            )
        modules.append(f'["{path}"] = {quote(code)},\n')
    marker = "Main.FetchRepoFile = function(path)\n"
    assert marker in loader
    loader = loader.replace(
        marker, marker + "\t\tif testSources[path] then return true, testSources[path] end\n", 1
    )
    import re
    loader = re.sub(
        r"Main\.ForceRemoteModules = \{ SaveInstance = true,[^\n]+\}",
        "Main.ForceRemoteModules = { SaveInstance = true, Explorer = true, Properties = true, Lib = true, RemoteCaller = true }",
        loader, count=1,
    )
    if test:
        stamp = "dex-explorer-perf-baseline" if ref else "dex-explorer-perf-regression"
        loader = re.sub(r'patch = "[^"]+"', f'patch = "{stamp}"', loader, count=1)
        loader = re.sub(
            r'Main\.ModuleCacheVersion = "[^"]+"',
            f'Main.ModuleCacheVersion = "{stamp}"',
            loader, count=1,
        )
    prefix = "local testSources = {\n" + "".join(modules) + "}\nlocal function boot()\n"
    suffix = "\nend\n"
    if test:
        suffix += TEST.replace("local patched = true", f"local patched = {'false' if ref else 'true'}")
    else:
        suffix += 'local state = boot()\nassert(type(state) == "table" and state.State == "ready", "Dex did not initialize")\nreturn {state = state.State, patch = state.Patch}\n'
    output.write_text(prefix + loader + suffix, encoding="utf-8")
    print(output, output.stat().st_size)


TEST = r'''
local patched = true
local run = game:GetService("RunService")
local folder = Instance.new("Folder")
folder.Name = "DexPerfFixture"
local matches = {}
local result = {}
local frameConn
local ok, err = xpcall(function()
    for i = 1, 6000 do
        local obj = Instance.new("Model")
        obj.Name = i % 12 == 0 and ("chest_" .. i) or ("other_" .. i)
        obj.Parent = folder
        if i % 12 == 0 then matches[#matches+1] = obj end
    end
    folder.Parent = workspace

    local state = boot()
    assert(type(state) == "table" and state.State == "ready", "Dex did not initialize")
    local main = state.Main
    local ex = main.Apps.Explorer
    assert(ex and ex.__PerfState, "local Explorer module not loaded")
    assert(ex.GetNode(folder) and ex.GetNode(matches[1]), "initial fixture not indexed")
    ex.Window:Show()
    task.wait()
    local maxFrame, frames = 0, 0
    frameConn = run.Heartbeat:Connect(function(dt) maxFrame=math.max(maxFrame,dt); frames+=1 end)
    local t = os.clock()
    ex.DoSearch("chest_")
    result.searchMs = math.floor((os.clock()-t)*1000+0.5)
    local tree, sv, sh, results = ex.__PerfState()
    local count = 0
    for _, obj in matches do if results[ex.GetNode(obj)] then count += 1 end end
    assert(count==#matches, "missing matches: "..count)
    result.matches = count
    result.visibleTree = #tree
    assert(ex.SearchExpanded[ex.GetNode(folder)],"ancestor not expanded")
    t=os.clock()
    local maxScroll = 0
    for i = 1, 45 do
        local now=os.clock()
        sv:ScrollTo(i*7)
        task.wait()
        maxScroll=math.max(maxScroll,os.clock()-now)
    end
    result.scrollMs=math.floor((os.clock()-t)*1000+0.5)
    result.maxScrollFrameMs=math.floor(maxScroll*1000+0.5)
    assert(ex.Index == sv.Index,"scroll index mismatch")
    t=os.clock()
    ex.Selection:Set(ex.GetNode(matches[1]))
    result.selectMs=math.floor((os.clock()-t)*1000+0.5)
    task.wait()
    ex.DoSearch("classname:Model chest_")
    local _,_,_,filtered=ex.__PerfState()
    assert(filtered[ex.GetNode(matches[1])],"class filter failed")
    ex.DoSearch("no_such_dexperf_match")
    local _,_,_,none=ex.__PerfState()
    assert(not none[ex.GetNode(matches[1])],"stale result")
    ex.DoSearch("")
    assert(ex.SearchExpanded[ex.GetNode(matches[1])]==nil,"clear search failed")
    ex.Selection:Clear()
    result.frames=frames
    result.maxFrameMs=math.floor(maxFrame*1000+0.5)
    frameConn:Disconnect()
    frameConn=nil

    if patched then
        local old = task.spawn(function() ex.DoSearch("other_") end)
        ex.DoSearch("chest_")
        task.wait()
        local _,_,_,current=ex.__PerfState()
        assert(current[ex.GetNode(matches[1])],"new search was overwritten")
        assert(not current[ex.GetNode(folder:FindFirstChild("other_1"))],"cancelled query result")
        ex.DoSearch("")
        result.cancelSearch = true

        local sys = ex.ClickSystem
        local btn = Instance.new("TextButton")
        sys:Add(btn)
        sys:Trigger(btn,1,0,0)
        local release, move = sys.ReleaseConn, sys.MoveConn
        assert(release and move and release.Connected and move.Connected,"press not registered")
        sys:Trigger(btn,1,0,0)
        assert(not release.Connected and not move.Connected,"previous press leaked")
        local lastRelease, lastMove = sys.ReleaseConn, sys.MoveConn
        sys:Remove(btn)
        btn:Destroy()
        assert(not lastRelease.Connected and not lastMove.Connected and sys.HoldTask==nil,"removed row leaked press")
        result.pressCleanup = true
    end
end,debug.traceback)
if frameConn then frameConn:Disconnect() end
folder:Destroy()
if not ok then error(err,0) end
print("DEX PERF TEST PASS",game:GetService("HttpService"):JSONEncode(result))
return result
'''


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--ref")
    parser.add_argument("--output", type=Path, default=Path(tempfile.gettempdir()) / "dex-perf-regression.luau")
    parser.add_argument("--launch-only", action="store_true")
    args = parser.parse_args()
    bundle(args.ref, args.output, not args.launch_only)

