"""Stage the two Rockchip components hidden by hardware/rockchip/.find-ignore."""
from pathlib import Path
import shutil
import tempfile

device = Path(__file__).resolve().parent
rockchip = device.parents[1] / "hardware/rockchip"
output = device / "mali-gralloc"


def adapt(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise RuntimeError(f"Unexpected Gralloc source in {path}")
    path.write_text(text.replace(old, new))


with tempfile.TemporaryDirectory(dir=device.parents[1] / ".repo") as temp:
    stage = Path(temp)
    for source in ("libgralloc/bifrost", "libhardware_rockchip"):
        shutil.copytree(rockchip / source, stage / Path(source).name,
                        ignore=shutil.ignore_patterns(".git", "*.disabled", "Android.mk"))
    (stage / "Android.bp").write_text("soong_namespace {}\n")
    base = stage / "bifrost"
    adapt(base / "build_compatibility/Android.bp", "arm.graphics-V3-ndk_platform",
          "arm.graphics-V3-ndk")
    adapt(base / "interfaces/aidl/Android.bp", 'name: "arm.graphics",',
          'name: "arm.graphics",\n    owner: "arm",')
    adapt(base / "interfaces/capabilities/Android.bp", 'package_name: "capabilities_type",',
          'package_name: "capabilities_type",\n    root_elements: ["feature", "capabilities"],')

    # Avoid invalidating Soong's graph on every incremental build.
    for src in stage.rglob("*"):
        if not src.is_file():
            continue
        dst = output / src.relative_to(stage)
        if not dst.exists() or dst.read_bytes() != src.read_bytes():
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, dst)
