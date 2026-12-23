import importlib.util
import pathlib
import unittest
p=pathlib.Path(__file__).resolve().parents[1]/'dev/android/select-packages.py'
spec=importlib.util.spec_from_file_location('selector',p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)

class TestCatalog(unittest.TestCase):
    def test_select(self):
        names=['platforms;android-35','platforms;android-36','platforms;android-37-preview','build-tools;36.0.0','build-tools;37.0.0-rc1','ndk;28.1.123','cmake;3.22.1','system-images;android-35;google_apis_playstore;x86_64','system-images;android-36;google_apis_playstore;arm64-v8a','system-images;android-34;google-tv;x86_64','system-images;android-36;android-tv;x86_64','system-images;android-35;android-wear;x86_64']
        chosen=m.select('\n'.join(n+' | 1 | test' for n in names))
        self.assertIn('platforms;android-36',chosen)
        self.assertIn('build-tools;36.0.0',chosen)
        self.assertIn('system-images;android-34;google-tv;x86_64',chosen)
        self.assertIn('system-images;android-35;android-wear;x86_64',chosen)
        self.assertFalse(any('preview' in x or 'arm64' in x or 'rc1' in x for x in chosen))
if __name__=='__main__': unittest.main()
