"""[STUDIO-VST] Links Perception Modular from the compiler's own LLVM output: a VST3 bundle with no C and no Steinberg SDK.

The compiler makes programs, not shared libraries (osprey#1052), so two things change on the way to the linker:
a VST3 method gets a name the host can find, and the library keeps its state after it has loaded, which a program
lets go of as it ends.
Usage: python3 scripts/installers/vst3.py <osprey> <song.pcp> <track> <out.vst3>
"""

import json
import pathlib
import plistlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ENTRIES = {
    "vstFactory": "GetPluginFactory",
    "vstEntered": "bundleEntry",
    "vstLeft": "bundleExit",
}
# The compiler writes a function of a namespace as the lengths and hexadecimal letters of both names.
PREFIX = f"__osp_6x{b'plugin'.hex()}_"
METHOD = re.compile(
    rf"^define internal (.*?@({PREFIX}\d+x((?:[0-9a-f]{{2}})+))\((.*))$", re.MULTILINE
)
RELEASE = re.compile(
    r"  (%r\d+) = load i8\*, i8\*\* (@[\w.]+)\n  call void @osp_release\(i8\* \1\)\n  store i8\* null, i8\*\* \2\n"
)


def library(ir: str) -> tuple[str, list[str]]:
    """The compiler's `ir` with its VST3 methods visible and its state kept, and the methods' C names."""
    names: dict[str, str] = {}
    for _, symbol, letters, arguments in METHOD.findall(ir):
        name = bytes.fromhex(letters).decode()
        if not name.startswith("vst"):
            continue
        if "swifterror" in arguments:
            sys.exit(
                f"vst3.py: {name} can raise an arithmetic fault, which C can't receive"
            )
        names[symbol] = ENTRIES.get(name, name)
    missing = set(ENTRIES.values()) - set(names.values())
    if missing:
        sys.exit(f"vst3.py: the plug-in has no {sorted(missing)}")
    ir = METHOD.sub(lambda m: f"define {m[1]}" if m[2] in names else m[0], ir)
    ir = re.sub(rf"@({PREFIX}\w+)", lambda m: f"@{names.get(m[1], m[1])}", ir)
    start = ir.index("define i32 @main(")
    end = ir.index("\n}", start)
    kept, count = RELEASE.subn("", ir[start:end])
    if not count:
        sys.exit("vst3.py: the compiler no longer releases state where this expects it")
    return ir[:start] + kept + ir[end:], sorted(names.values())


def main() -> None:
    """Build the bundle."""
    osprey, song, track, out = (
        sys.argv[1],
        pathlib.Path(sys.argv[2]),
        sys.argv[3],
        pathlib.Path(sys.argv[4]),
    )
    ir, names = library(
        subprocess.run(
            [osprey, str(ROOT / "src/studio/plugin"), "--memory=arc", "--llvm"],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
    )
    shutil.rmtree(out, ignore_errors=True)
    binary = out / "Contents/MacOS/Perception Modular"
    binary.parent.mkdir(parents=True)
    (out / "Contents/Resources").mkdir()
    work = out.parent / "plugin.ll"
    work.write_text(ir)
    exports = out.parent / "plugin.exports"
    exports.write_text("".join(f"_{name}\n" for name in names))
    # Beside the compiler in its release archive, in lib beside its bin from Homebrew.
    tool = pathlib.Path(osprey).resolve().parent
    runtime = next(
        folder / "libfiber_runtime_arc.a"
        for folder in (tool, tool.parent / "lib")
        if (folder / "libfiber_runtime_arc.a").exists()
    )
    subprocess.run(
        [
            "xcrun",
            "clang",
            "-bundle",
            "-O2",
            "-Wno-override-module",
            str(work),
            str(runtime),
            "-lffi",
            "-Wl,-init,_main",
            f"-Wl,-exported_symbols_list,{exports}",
            "-Wl,-dead_strip",
            "-o",
            str(binary),
        ],
        check=True,
    )
    project = json.loads(song.read_text())
    project["tracks"] = [t for t in project["tracks"] if t["name"] == track]
    if not project["tracks"]:
        sys.exit(f"vst3.py: {song} has no track {track}")
    project["tracks"][0] |= {
        "notes": [],
        "envelopes": [],
        "sends": [],
        "placements": [],
        "bus": "",
    }
    project |= {"buses": [], "cables": [], "clips": []}
    (out / "Contents/Resources/patch.pcp").write_text(json.dumps(project))
    with (out / "Contents/Info.plist").open("wb") as target:
        plistlib.dump(
            {
                "CFBundleIdentifier": "com.nimblesite.PerceptionModular",
                "CFBundleName": "Perception Modular",
                "CFBundleExecutable": binary.name,
                "CFBundlePackageType": "BNDL",
                "CFBundleVersion": "0.0.0",
                "CFBundleShortVersionString": "0.0.0",
            },
            target,
        )
    (out / "Contents/PkgInfo").write_text("BNDL????")
    subprocess.run(
        ["codesign", "--force", "--sign", "-", str(out)],
        check=True,
        capture_output=True,
    )


if __name__ == "__main__":
    main()
