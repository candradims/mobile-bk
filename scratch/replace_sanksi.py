import os

directories = [
    r'c:\project\mobile_bk\lib\screens\admin\DaftarPelanggaran',
    r'c:\project\mobile_bk\lib\screens\admin\DataPelanggaran',
    r'c:\project\mobile_bk\lib\screens\admin\LaporanPelanggaran',
    r'c:\project\mobile_bk\lib\screens\OrangTua',
    r'c:\project\mobile_bk\lib\screens\siswa'
]

def process_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    original = content
    content = content.replace('Hukuman', 'Sanksi')
    content = content.replace('_hukuman', '_sanksi')
    content = content.replace('hukumanOptions', 'sanksiOptions')
    content = content.replace('getHukuman', 'getSanksi')
    
    # Protect DB keys
    content = content.replace('hukuman_diberikan', 'TMP_HUKUM_DIB')
    content = content.replace("'hukuman'", 'TMP_HUKUM_KEY')
    content = content.replace('"hukuman"', 'TMP_HUKUM_KEY_DBL')
    
    # replace remaining lowercase hukuman to sanksi
    content = content.replace('hukuman', 'sanksi')
    
    # restore protected keys
    content = content.replace('TMP_HUKUM_DIB', 'hukuman_diberikan')
    content = content.replace('TMP_HUKUM_KEY', "'hukuman'")
    content = content.replace('TMP_HUKUM_KEY_DBL', '"hukuman"')

    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f'Updated: {filepath}')

for d in directories:
    if os.path.isfile(d):
        process_file(d)
    elif os.path.isdir(d):
        for root, dirs, files in os.walk(d):
            for file in files:
                if file.endswith('.dart'):
                    process_file(os.path.join(root, file))
print('Done!')
