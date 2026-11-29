#pragma once
// Provision HTTPS endpoint and current + next RSA3072 public keys before deployment.
// Empty configuration deliberately denies all grants. No V4 fallback.
#define MIZZE_V5_ENDPOINT @""
#define MIZZE_V5_PUBLIC_KEYS (@{})
