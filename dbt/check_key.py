from cryptography.hazmat.primitives import serialization
import hashlib, base64

key = serialization.load_pem_private_key(
    open(r"C:\Users\nithi\.dbt\rsa_key.p8", "rb").read(), None
)
der = key.public_key().public_bytes(
    serialization.Encoding.DER,
    serialization.PublicFormat.SubjectPublicKeyInfo,
)
print("SHA256:" + base64.b64encode(hashlib.sha256(der).digest()).decode())
