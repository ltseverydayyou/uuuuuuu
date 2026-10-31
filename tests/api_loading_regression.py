import argparse
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def section(text, first, last):
    start = text.index(first)
    return text[start:text.index(last, start)]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--luau", default="luau")
    args = parser.parse_args()
    text = (ROOT / "DexPlusBackup.luau").read_text(encoding="utf-8")
    fetch = section(text, "\tMain.FetchAPI = function", "\tMain.FetchRMD = function")
    local = section(text, "\tMain.LocalDepsUpToDate = function", "\tMain.Init = function")
    ver = section(text, '\t\tif Main.Elevated then\n\t\t\tlocal fileVer', '\t\t-- Fetch external deps')
    save = section(text, '\t\tif Main.Elevated and env.writefile and not Main.LocalDepsUpToDate() then', '\t\t-- Load other modules')
    code = "return function(ctx)\nsetfenv(1, ctx)\n" + local + fetch
    code += "Main.CheckVersion = function()\n" + ver + "end\n"
    code += "Main.SaveDeps = function()\n" + save + "end\nreturn Main\nend\n"
    with tempfile.TemporaryDirectory(prefix="dex-api-") as temp:
        base = Path(temp)
        (base / "runtime.luau").write_text(code, encoding="utf-8")
        test = 'local factory = require("./runtime")\n' + (ROOT / "tests/api_loading_regression.luau").read_text(encoding="utf-8")
        (base / "test.luau").write_text(test, encoding="utf-8")
        subprocess.run([args.luau, str(base / "test.luau")], check=True)


if __name__ == "__main__":
    main()
