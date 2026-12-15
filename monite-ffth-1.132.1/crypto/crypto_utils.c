#include <CommonCrypto/CommonCryptor.h>
#include <CommonCrypto/CommonHMAC.h>
#include "base64.h"
#include <string.h>
#include <stdlib.h>
#include <unistd.h>

void generate_random_iv(uint8_t iv[16]) {
    arc4random_buf(iv, 16);
}

void generate_random_salt(uint8_t salt[16]) {
    arc4random_buf(salt, 16);
}

int encrypt_and_package(const uint8_t *plaintext, size_t plaintext_len, const uint8_t key[32],
                       char *out_base64, size_t *out_len) {
    // 1. Gerar salt e IV
    uint8_t salt[16], iv[16];
    generate_random_salt(salt);
    generate_random_iv(iv);

    // 2. Calcular tamanho com padding
    size_t block_size = 16;
    size_t padded_len = ((plaintext_len + block_size - 1) / block_size) * block_size;
    if (padded_len == plaintext_len) padded_len += block_size;

    // 3. Criptografar com AES-CBC e padding PKCS7
    uint8_t *cipher = malloc(padded_len);
    if (!cipher) return 0;

    size_t cipher_len = 0;
    CCCryptorStatus status = CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                     key, kCCKeySizeAES256, iv,
                                     plaintext, plaintext_len, cipher, padded_len, &cipher_len);
    if (status != kCCSuccess) {
        free(cipher);
        return 0;
    }

    // 4. Gerar HMAC (salt + iv + cipher)
    size_t mac_data_len = 16 + 16 + cipher_len;
    uint8_t *mac_data = malloc(mac_data_len);
    if (!mac_data) {
        free(cipher);
        return 0;
    }
    memcpy(mac_data, salt, 16);
    memcpy(mac_data + 16, iv, 16);
    memcpy(mac_data + 32, cipher, cipher_len);

    uint8_t mac[32];
    CCHmac(kCCHmacAlgSHA256, key, 32, mac_data, mac_data_len, mac);

    // 5. Montar pacote final: salt + iv + cipher + mac
    size_t total_len = mac_data_len + 32;
    uint8_t *final_buf = malloc(total_len);
    if (!final_buf) {
        free(cipher);
        free(mac_data);
        return 0;
    }
    memcpy(final_buf, mac_data, mac_data_len);
    memcpy(final_buf + mac_data_len, mac, 32);

    // 6. Codificar em Base64
    size_t base64_len = ((total_len + 2) / 3) * 4 + 1; // +1 para terminação nula
    if (*out_len < base64_len) {
        free(cipher);
        free(mac_data);
        free(final_buf);
        return 0; // Buffer de saída muito pequeno
    }
    base64_encode(final_buf, (BYTE *)out_base64, total_len, 0);
    *out_len = strlen(out_base64);

    // 7. Limpar memória
    free(cipher);
    free(mac_data);
    free(final_buf);
    return 1;
}

bool decrypt_and_validate(const uint8_t* base64Data, size_t base64Len,
                          const uint8_t key[32],
                          uint8_t* out, size_t* out_len)
{
    if (!base64Data || base64Len == 0 || !key || !out_len) {
        return false;
    }

    // 1) Tamanho máximo possível do decode Base64
    //    (cada 4 chars viram até 3 bytes) + margem
    size_t maxDecoded = (base64Len / 4) * 3 + 3;
    if (maxDecoded < 16 + 16 + 32) { // tem que comportar salt+iv+mac no mínimo
        return false;
    }

    uint8_t *decoded = (uint8_t *)malloc(maxDecoded);
    if (!decoded) return false;

    // 2) Decodifica Base64 para buffer dinâmico
    size_t decodedLen = base64_decode((const BYTE*)base64Data, decoded, base64Len);
    if (decodedLen < (16 + 16 + 32)) {
        free(decoded);
        return false;
    }

    // 3) Separa componentes com checagem de limites
    const uint8_t *salt = decoded;               // 16
    const uint8_t *iv   = decoded + 16;          // 16
    const uint8_t *cipher;
    size_t macOffset   = decodedLen - 32;
    if (macOffset < 32) { // overflow/underflow guard
        free(decoded);
        return false;
    }
    const uint8_t *mac = decoded + macOffset;

    // dados entre (salt+iv) e mac são o cipher
    size_t cipherOffset = 16 + 16;
    if (macOffset < cipherOffset) {
        free(decoded);
        return false;
    }
    size_t cipher_len = macOffset - cipherOffset;
    cipher = decoded + cipherOffset;

    if (cipher_len == 0) {
        free(decoded);
        return false;
    }

    // 4) Verifica HMAC: HMAC(key, salt||iv||cipher)
    uint8_t computed_mac[32];
    CCHmac(kCCHmacAlgSHA256, key, 32, decoded, cipherOffset + cipher_len, computed_mac);
    if (memcmp(mac, computed_mac, 32) != 0) {
        free(decoded);
        return false;
    }

    // 5) Descriptografa AES-256-CBC/PKCS7
    size_t decBufCap = cipher_len + 16; // margem para padding
    uint8_t *plain = (uint8_t *)malloc(decBufCap);
    if (!plain) {
        free(decoded);
        return false;
    }

    size_t plainLen = 0;
    CCCryptorStatus st = CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                 key, 32, iv,
                                 cipher, cipher_len,
                                 plain, decBufCap, &plainLen);

    if (st != kCCSuccess || plainLen == 0) {
        free(plain);
        free(decoded);
        return false;
    }

    // 6) Copia para o buffer do chamador se couber;
    //    se não couber, informa o tamanho necessário em *out_len e falha.
    if (!out || *out_len < plainLen) {
        *out_len = plainLen;   // informa o tamanho necessário
        free(plain);
        free(decoded);
        return false;
    }

    memcpy(out, plain, plainLen);
    *out_len = plainLen;

    free(plain);
    free(decoded);
    return true;
}