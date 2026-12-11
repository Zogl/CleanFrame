"""Build an unsigned public-font widget with YOUR OWN app identity.

Fork addition (not upstream). Intended for installers that sign a custom .wgt
themselves, such as Apps2Samsung ("Custom WGT"). No TV, SDK or credentials used.

Usage:
    python3 scripts/export-personal.py <PACKAGE_ID> [APP_NAME]

PACKAGE_ID: ten letters/digits, e.g. Du3XNYXC92. APP_NAME defaults to CleanFrame.
Output: dist/CleanFrame-<PACKAGE_ID>-unsigned.wgt
"""
import hashlib
import sys
import zipfile

from font_assets import ROOT, write_widget_archive
from local_config import validate_identity

if len(sys.argv) not in (2, 3):
    sys.exit(__doc__)
package_id = sys.argv[1]
identity = {'package_id': package_id, 'app_id': package_id + '.' + (sys.argv[2] if len(sys.argv) == 3 else 'CleanFrame')}
validate_identity(identity)

output = ROOT / 'dist' / ('CleanFrame-' + package_id + '-unsigned.wgt')
output.parent.mkdir(exist_ok=True)
write_widget_archive(output, include_private=False, identity=identity)
with zipfile.ZipFile(output, 'a', zipfile.ZIP_DEFLATED) as archive:
    names = archive.namelist()
    assert not any(name.startswith('assets/private-fonts/') for name in names), 'Private font in widget'
    config = archive.read('config.xml').decode()
    assert 'package="' + identity['package_id'] + '"' in config and 'id="' + identity['app_id'] + '"' in config
    for notice in ['LICENSE', 'THIRD_PARTY_NOTICES.md']:
        archive.write(ROOT / notice, notice)
print('Created ' + str(output.relative_to(ROOT)))
print('Identity: package=' + identity['package_id'] + ' app=' + identity['app_id'])
print('sha256 ' + hashlib.sha256(output.read_bytes()).hexdigest())
print('Unsigned. Sign it with your own certificate (e.g. Apps2Samsung custom WGT) before installing.')
