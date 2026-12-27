import unittest, tempfile, pathlib, base64
from validate import validate
from contextlib import redirect_stdout
from io import StringIO

class London(unittest.TestCase):
    def test_profiles(self):
        key = base64.b64encode(bytes(range(32))).decode()
        config = f"""[Interface]
Address = 10.14.0.2/16
PrivateKey = {key}
DNS = 1.1.1.1, 1.0.0.1
[Peer]
PublicKey = {key}
AllowedIPs = 0.0.0.0/0
Endpoint = uk-lon.prod.surfshark.com:51820
"""
        with tempfile.TemporaryDirectory() as tmp:
            p = pathlib.Path(tmp)/"wg.conf"
            p.write_text(config)
            with redirect_stdout(StringIO()) as out:
                validate(p)
            self.assertEqual(out.getvalue().strip(),"10.14.0.2/16 1.1.1.1 1.0.0.1")
            for old,new in [(key,"<insert_your_private_key_here>"),("uk-lon","us-den"),("/0","/8"),("DNS","PostUp = echo test\nDNS"),("1.1.1.1","invalid")]:
                with self.subTest(old=old),self.assertRaises(ValueError):
                    p.write_text(config.replace(old,new,1))
                    validate(p)
