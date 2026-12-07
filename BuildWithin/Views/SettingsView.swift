//
//  SettingsView.swift
//  BuildWithin
//
//  Created by Karthik Venkatesh on 12/27/25.
//

import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = ""
    @State private var isSecureEntry: Bool = true
    @State private var showSaveSuccess: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // API Key Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("OpenAI API Key")
                                .font(.headline)
                                .foregroundColor(.appTextPrimary)
                            
                            Text("Required for voice input and AI-powered features. Your key is stored securely in iOS Keychain.")
                                .font(.caption)
                                .foregroundColor(.appTextSecondary)
                            
                            HStack {
                                if isSecureEntry {
                                    SecureField("sk-...", text: $apiKey)
                                        .textFieldStyle(.roundedBorder)
                                        .autocapitalization(.none)
                                        .autocorrectionDisabled()
                                } else {
                                    TextField("sk-...", text: $apiKey)
                                        .textFieldStyle(.roundedBorder)
                                        .autocapitalization(.none)
                                        .autocorrectionDisabled()
                                }
                                
                                Button(action: {
                                    isSecureEntry.toggle()
                                }) {
                                    Image(systemName: isSecureEntry ? "eye.slash.fill" : "eye.fill")
                                        .foregroundColor(.appTextSecondary)
                                }
                            }
                            
                            HStack(spacing: 12) {
                                Button(action: saveAPIKey) {
                                    HStack {
                                        Image(systemName: "key.fill")
                                        Text("Save Key")
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(apiKey.isEmpty ? Color.appInactiveGray : Color.appPrimaryGreen)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                                }
                                .disabled(apiKey.isEmpty)
                                
                                if KeychainManager.shared.hasAPIKey() {
                                    Button(action: {
                                        showDeleteConfirmation = true
                                    }) {
                                        HStack {
                                            Image(systemName: "trash.fill")
                                            Text("Delete")
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.red)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                    }
                                }
                            }
                            
                            if showSaveSuccess {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("API key saved successfully!")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                }
                                .transition(.opacity)
                            }
                            
                            if KeychainManager.shared.hasAPIKey() && !showSaveSuccess {
                                HStack {
                                    Image(systemName: "checkmark.shield.fill")
                                        .foregroundColor(.green)
                                    Text("API key is configured")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                }
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        // Info Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("How to get your API key")
                                .font(.headline)
                                .foregroundColor(.appTextPrimary)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                InfoRow(number: "1", text: "Visit https://platform.openai.com/api-keys")
                                InfoRow(number: "2", text: "Sign in or create an account")
                                InfoRow(number: "3", text: "Click 'Create new secret key'")
                                InfoRow(number: "4", text: "Copy the key (starts with 'sk-')")
                                InfoRow(number: "5", text: "Paste it above and save")
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                    }
                    .padding()
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                loadAPIKeyStatus()
            }
            .alert("Delete API Key", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteAPIKey()
                }
            } message: {
                Text("Are you sure you want to delete your API key? Voice input and AI features will stop working until you add a new key.")
            }
        }
    }
    
    private func loadAPIKeyStatus() {
        // Don't load the actual key for security, just check if it exists
        if KeychainManager.shared.hasAPIKey() {
            // Show masked key indicator
            apiKey = "••••••••••••••••"
            isSecureEntry = true
        } else {
            apiKey = ""
        }
    }
    
    private func saveAPIKey() {
        guard !apiKey.isEmpty else { return }
        
        // Don't save if it's the masked placeholder
        if apiKey == "••••••••••••••••" {
            return
        }
        
        let success = KeychainManager.shared.saveAPIKey(apiKey)
        if success {
            showSaveSuccess = true
            isSecureEntry = true
            apiKey = "••••••••••••••••"
            
            // Hide success message after 3 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation {
                    showSaveSuccess = false
                }
            }
        }
    }
    
    private func deleteAPIKey() {
        KeychainManager.shared.deleteAPIKey()
        apiKey = ""
        showSaveSuccess = false
    }
}

struct InfoRow: View {
    let number: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(Color.appPrimaryGreen)
                .clipShape(Circle())
            
            Text(text)
                .font(.caption)
                .foregroundColor(.appTextSecondary)
        }
    }
}

#Preview {
    SettingsView()
}
