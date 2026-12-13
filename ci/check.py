"""Check both the Xcode export and the final unsigned device archive."""
import pathlib
import plistlib
import sys
import zipfile

src = pathlib.Path(sys.argv[1])
if src.is_dir():
    proj = src / 'MintMarket.xcodeproj'
    assert (proj/'xcshareddata/xcschemes/MintMarket.xcscheme').is_file()
    pbx = (proj/'project.pbxproj').read_text(encoding="utf-8")
    assert 'MintMarket.pck in Resources' in pbx
    assert 'PRODUCT_BUNDLE_IDENTIFIER = com.mintmarket.sever;' in pbx
    assert 'TARGETED_DEVICE_FAMILY = "1";' in pbx
    assert (src/'MintMarket.pck').stat().st_size > 3000000
    for lib in ['MintMarket', 'MoltenVK', 'AccessKit']:
        assert list((src/(lib+'.xcframework')/'ios-arm64').glob('*.a')), lib
    info = plistlib.loads((src/'MintMarket/MintMarket-Info.plist').read_bytes())
else:
    with zipfile.ZipFile(src) as z:
        prefix = "Payload/MintMarket.app/"
        assert z.testzip() is None
        info = plistlib.loads(z.read(prefix+'Info.plist'))
        assert info['CFBundleIdentifier'] == 'com.mintmarket.sever'
        assert info['CFBundleSupportedPlatforms'] == ['iPhoneOS']
        assert info["UIDeviceFamily"] == [1]
        assert z.getinfo(prefix+'MintMarket.pck').file_size > 3000000
        assert z.getinfo(prefix+info['CFBundleExecutable']).external_attr >> 16 & 0o111
        assert prefix+'embedded.mobileprovision' not in z.namelist()
assert info.get("NSLocalNetworkUsageDescription")
assert set(info["UISupportedInterfaceOrientations"]) == {
    "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
print("OK", src.name)

