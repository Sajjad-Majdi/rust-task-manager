//! The signature check of one entry of the update list: ECDSA P-256 with SHA-256, checked by Windows (CNG).
//! `sig` is base64 of r||s over "wintools-update-v1\n<key>\n<version>\n<size>\n<sha256>" (no newline at the end).
use windows::Win32::Security::Cryptography::*;

/// The release key: x||y.
const PUBLIC_KEY: &str = "a8a7da010fb5fe0e1bdbdd7fbbe97fdb90416c33805a7afd04abc1dbfc9cdaad38d6c4334150a1155e78bde05847f72d714de0d10ae6b6a4a6c2c2d523b44634";

/// SHA-256 of `data` as lower case hex.
pub fn sha256_hex(data: &[u8]) -> Option<String> {
    let hash = sha256(data)?;
    Some(hash.iter().map(|b| format!("{b:02x}")).collect())
}

fn sha256(data: &[u8]) -> Option<[u8; 32]> {
    let mut hash = [0u8; 32];
    unsafe { BCryptHash(BCRYPT_SHA256_ALG_HANDLE, None, data, &mut hash) }.is_ok().then_some(hash)
}

fn base64(s: &str) -> Option<Vec<u8>> {
    let (mut out, mut acc, mut bits) = (vec![], 0u32, 0);
    for c in s.trim_end_matches('=').bytes() {
        let v = match c {
            b'A'..=b'Z' => c - b'A',
            b'a'..=b'z' => c - b'a' + 26,
            b'0'..=b'9' => c - b'0' + 52,
            b'+' => 62,
            b'/' => 63,
            _ => return None,
        };
        acc = (acc << 6) | v as u32;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits) as u8);
        }
    }
    Some(out)
}

/// Is `sig` the release key's signature of this entry? `key` is the entry's name in the list ("fm", "tm").
pub fn verify(key: &str, version: &str, size: u64, sha256_hex: &str, sig: &str) -> bool {
    if sha256_hex.len() != 64 || !sha256_hex.bytes().all(|c| matches!(c, b'0'..=b'9' | b'a'..=b'f')) {
        return false;
    }
    let Some(sig) = base64(sig).filter(|s| s.len() == 64) else { return false };
    let Some(hash) = sha256(format!("wintools-update-v1\n{key}\n{version}\n{size}\n{sha256_hex}").as_bytes()) else { return false };
    // BCRYPT_ECCKEY_BLOB: magic, key length, then x and y
    let mut blob = Vec::with_capacity(72);
    blob.extend_from_slice(&BCRYPT_ECDSA_PUBLIC_P256_MAGIC.to_le_bytes());
    blob.extend_from_slice(&32u32.to_le_bytes());
    blob.extend((0..PUBLIC_KEY.len()).step_by(2).filter_map(|i| u8::from_str_radix(&PUBLIC_KEY[i..i + 2], 16).ok()));
    unsafe {
        let mut public = BCRYPT_KEY_HANDLE::default();
        if BCryptImportKeyPair(BCRYPT_ECDSA_P256_ALG_HANDLE, None, BCRYPT_ECCPUBLIC_BLOB, &mut public, &blob, 0).is_err() {
            return false;
        }
        let ok = BCryptVerifySignature(public, None, &hash, &sig, BCRYPT_FLAGS(0)).is_ok();
        let _ = BCryptDestroyKey(public);
        ok
    }
}
