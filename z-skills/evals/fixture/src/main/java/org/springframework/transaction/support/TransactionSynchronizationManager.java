package org.springframework.transaction.support;
public class TransactionSynchronizationManager {
    public static boolean isActualTransactionActive() { return true; }
    public static void registerSynchronization(TransactionSynchronization synchronization) {}
}
