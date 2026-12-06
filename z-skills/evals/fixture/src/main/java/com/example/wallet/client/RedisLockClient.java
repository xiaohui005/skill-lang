package com.example.wallet.client;

public interface RedisLockClient {
    boolean tryLock(String key, long ttlSeconds);
    void unlock(String key);
}
