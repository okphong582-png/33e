#pragma once
#import <Security/Security.h>
#import <CommonCrypto/CommonHMAC.h>
#import <CommonCrypto/CommonCryptor.h>
static inline void MizzeWipe(void *bytes,size_t size){volatile unsigned char *p=(volatile unsigned char *)bytes;while(size--)*p++=0;}
static inline NSDictionary *MizzeOpenKernelProfile(NSDictionary *p,SecKeyRef privateKey){
 if(!privateKey||![p[@"sealedProfile"]isKindOfClass:NSDictionary.class])return nil;NSDictionary *s=p[@"sealedProfile"];
 if(![s[@"alg"]isEqual:@"P256-HKDF-A256CBC-HS512-v1"])return nil;
 for(NSString *key in @[@"ephemeral",@"aad",@"iv",@"ciphertext",@"tag"])if(![s[key]isKindOfClass:NSString.class])return nil;
 NSData *pub=[[NSData alloc]initWithBase64EncodedString:s[@"ephemeral"] options:0],*aad=[[NSData alloc]initWithBase64EncodedString:s[@"aad"] options:0],*iv=[[NSData alloc]initWithBase64EncodedString:s[@"iv"] options:0],*cipher=[[NSData alloc]initWithBase64EncodedString:s[@"ciphertext"] options:0],*tag=[[NSData alloc]initWithBase64EncodedString:s[@"tag"] options:0];
 if(pub.length!=65||((const unsigned char *)pub.bytes)[0]!=4||!aad.length||aad.length>4096||iv.length!=16||!cipher.length||cipher.length>4096||cipher.length%16||tag.length!=32)return nil;
 id values=[NSJSONSerialization JSONObjectWithData:aad options:0 error:nil];if(![values isKindOfClass:NSDictionary.class])return nil;
 for(NSString *key in @[@"keyHash",@"deviceHash",@"sessionId",@"build",@"challengeId",@"nonce",@"seq",@"role",@"features",@"issuedAt",@"expiresAt"])if(!values[key]||![values[key]isEqual:p[key]])return nil;
 NSString *nonce=p[@"nonce"];if(![nonce isKindOfClass:NSString.class]||nonce.length!=64)return nil;unsigned char salt[32];for(unsigned i=0;i<32;i++){unsigned value=0;if([[nonce substringWithRange:NSMakeRange(i*2,2)]rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"]invertedSet]].location!=NSNotFound)return nil;NSScanner *scan=[NSScanner scannerWithString:[nonce substringWithRange:NSMakeRange(i*2,2)]];if(![scan scanHexInt:&value])return nil;salt[i]=(unsigned char)value;}
 SecKeyRef peer=SecKeyCreateWithData((__bridge CFDataRef)pub,(__bridge CFDictionaryRef)@{(__bridge id)kSecAttrKeyType:(__bridge id)kSecAttrKeyTypeECSECPrimeRandom,(__bridge id)kSecAttrKeyClass:(__bridge id)kSecAttrKeyClassPublic,(__bridge id)kSecAttrKeySizeInBits:@256},NULL);if(!peer)return nil;
 NSData *shared=CFBridgingRelease(SecKeyCopyKeyExchangeResult(privateKey,kSecKeyAlgorithmECDHKeyExchangeStandard,peer,(__bridge CFDictionaryRef)@{(__bridge id)kSecKeyKeyExchangeParameterRequestedSize:@32},NULL));CFRelease(peer);if(shared.length!=32)return nil;
 unsigned char prk[32],keys[64];CCHmac(kCCHmacAlgSHA256,salt,32,shared.bytes,shared.length,prk);NSMutableData *input=[aad mutableCopy];unsigned char one=1;[input appendBytes:&one length:1];CCHmac(kCCHmacAlgSHA256,prk,32,input.bytes,input.length,keys);
 input=[NSMutableData dataWithBytes:keys length:32];[input appendData:aad];unsigned char two=2;[input appendBytes:&two length:1];CCHmac(kCCHmacAlgSHA256,prk,32,input.bytes,input.length,keys+32);
 CCHmacContext mac;CCHmacInit(&mac,kCCHmacAlgSHA512,keys,32);CCHmacUpdate(&mac,aad.bytes,aad.length);CCHmacUpdate(&mac,iv.bytes,iv.length);CCHmacUpdate(&mac,cipher.bytes,cipher.length);unsigned char al[8];uint64_t bits=(uint64_t)aad.length*8;for(int i=7;i>=0;--i){al[i]=(unsigned char)bits;bits>>=8;}CCHmacUpdate(&mac,al,8);unsigned char expected[64];CCHmacFinal(&mac,expected);unsigned char difference=0;for(unsigned i=0;i<32;i++)difference|=expected[i]^((const unsigned char *)tag.bytes)[i];
 NSDictionary *result=nil;if(!difference){NSMutableData *plain=[NSMutableData dataWithLength:cipher.length+16];size_t written=0;if(CCCrypt(kCCDecrypt,kCCAlgorithmAES,kCCOptionPKCS7Padding,keys+32,32,iv.bytes,cipher.bytes,cipher.length,plain.mutableBytes,plain.length,&written)==kCCSuccess){plain.length=written;id decoded=[NSJSONSerialization JSONObjectWithData:plain options:0 error:nil];if([decoded isKindOfClass:NSDictionary.class])result=decoded;}MizzeWipe(plain.mutableBytes,plain.length);}
 MizzeWipe(keys,sizeof(keys));MizzeWipe(prk,sizeof(prk));MizzeWipe(expected,sizeof(expected));MizzeWipe(&mac,sizeof(mac));MizzeWipe(input.mutableBytes,input.length);return result;
}
