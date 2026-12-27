import base64, configparser, sys, ipaddress

def validate(path):
    c = configparser.ConfigParser(interpolation=None)
    with open(path, encoding="utf-8-sig") as f:
        c.read_file(f)
    if c.sections() != ["Interface", "Peer"] or c.defaults():
        raise ValueError
    i, p = c["Interface"], c["Peer"]
    if set(i) != {"privatekey","address","dns"} or set(p) - {"publickey","endpoint","allowedips","persistentkeepalive"}:
        raise ValueError
    for key in (i["PrivateKey"],p["PublicKey"]):
        raw = base64.b64decode(key, validate=True)
        if len(raw)!=32 or not any(raw):
            raise ValueError
    if p["Endpoint"]!="uk-lon.prod.surfshark.com:51820" or p["AllowedIPs"]!="0.0.0.0/0":
        raise ValueError
    address = ipaddress.IPv4Interface(i["Address"])
    dns = [str(ipaddress.IPv4Address(x.strip())) for x in i["DNS"].split(",")]
    print(address, *dns)

if __name__=="__main__":
    try:
        validate(sys.argv[1])
    except Exception:
        sys.exit("Invalid London profile. Check dedicated private key, peer and IPv4 settings.")
