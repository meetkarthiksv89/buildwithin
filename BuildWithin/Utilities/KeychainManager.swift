//
//  KeychainManager.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/31/25.
//

import Foundation
import Security

/// Secure storage manager for sensitive data using iOS Keychain
class KeychainManager {
    static let shared = KeychainManager()
    
    private let service = "com.buildwithin.app"
    private let apiKeyKey = "OPENAI_API_KEY"
    
    private init() {}
    
    /// Save API key to Keychain
    /// - Parameter key: The API key to store
    /// - Returns: True if successful, false otherwise
    @discardableResult
    func saveAPIKey(_ key: String) -> Bool {
        // Delete existing key first
        deleteAPIKey()
        
        guard let data = key.data(using: .utf8) else {
            return false
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyKey,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }
    
    /// Retrieve API key from Keychain
    /// - Returns: The API key if found, nil otherwise
    func getAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyKey,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return key
    }
    
    /// Delete API key from Keychain
    /// - Returns: True if successful, false otherwise
    @discardableResult
    func deleteAPIKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: apiKeyKey
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
    
    /// Check if API key exists in Keychain
    /// - Returns: True if API key exists, false otherwise
    func hasAPIKey() -> Bool {
        return getAPIKey() != nil
    }
}
