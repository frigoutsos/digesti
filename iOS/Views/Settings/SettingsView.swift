//
//  SettingsView.swift
//
//  View to contain settings for the application.
//
import SwiftUI
import SwiftData

struct SettingsView: View {
    // Access the configured model context
    @Environment(\.modelContext) private var modelContext

    // Store the user's preferred theme in the app storage
    @AppStorage("appTheme") private var appThemeRawValue: String = AppTheme.system.rawValue

    // State to keep track if the user wants the Bristol stool reference sheet
    @State private var presentStoolSheet: Bool = false
    
    // State to keep track if the user is viewing the medical disclaimer
    @State private var presentDisclaimer: Bool = false
    @State private var showingClearAllConfirmation = false
    @State private var showingClearEpisodesConfirmation = false
    @State private var showingClearMealsConfirmation = false
    
    // Allow the user to click cancel and dismiss the Bristol Stool chart
    @Environment(\.dismiss) private var dismiss

    // Binding to hold the selected theme
    private var selectedThemeBinding: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: appThemeRawValue) ?? .system },
            set: { appThemeRawValue = $0.rawValue }
        )
    }
        
    // State to keep track of our ViewModel object
    @State private var viewModel = SettingsViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                //
                Section("Information") {
                    Button {
                        presentStoolSheet = true
                    } label: {
                        Label("Bristol Stool Scale Reference Sheet", systemImage: "book.fill")
                    }
                    .foregroundStyle(.primary)
                    .sheet(isPresented: $presentStoolSheet) {
                        NavigationStack {
                            VStack {
                                BristolScaleListView()
                                    .navigationBarTitleDisplayMode(.inline)
                                    .toolbar {
                                        ToolbarItem(placement: .topBarTrailing) {
                                            Button {
                                                presentStoolSheet = false
                                            } label: {
                                                Image(systemName: "xmark")
                                            }
                                        }
                                    }
                            }
                        }
                    }
                }
                
                // Theme selection button
                Section("Appearance") {
                    Picker(selection: selectedThemeBinding) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.displayName)
                                .tag(theme)
                        }
                    } label: {
                        Label("Theme", systemImage: "moon.fill")
                    }
                    .foregroundStyle(.primary)
                }

                // Data management button
                Section("Data") {
                    clearDataButton(
                        title: "Clear Episodes",
                        icon: "waveform.path.ecg",
                        confirmationTitle: "Clear Episode Data?",
                        message: "This will permanently delete all episode data. Meal data will be kept.",
                        isPresented: $showingClearEpisodesConfirmation
                    ) {
                        viewModel.clearEpisodes(modelContext: modelContext)
                    }

                    clearDataButton(
                        title: "Clear Meals",
                        icon: "fork.knife",
                        confirmationTitle: "Clear Meal Data?",
                        message: "This will permanently delete all meal data. Episode data will be kept.",
                        isPresented: $showingClearMealsConfirmation
                    ) {
                        viewModel.clearMeals(modelContext: modelContext)
                    }

                    clearDataButton(
                        title: "Clear All Data",
                        icon: "trash.fill",
                        confirmationTitle: "Clear All Data?",
                        message: "This will permanently delete all Episode and Meal data.",
                        isPresented: $showingClearAllConfirmation
                    ) {
                        viewModel.clearAllData(modelContext: modelContext)
                    }
                }
                
                // Medical Information
                Section("Medical Information") {
                    Button() {
                        presentDisclaimer = true
                    } label: {
                        Label("Medical Disclaimer", systemImage: "info.circle")
                    }
                    .foregroundStyle(.primary)
                    .sheet(isPresented: $presentDisclaimer) {
                        NavigationStack {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Medical Disclaimer")
                                        .font(.title2.bold())
                                    
                                    Text("Digesti is intended for personal health tracking and informational purposes only. It is not a medical device and does not provide medical advice, diagnosis, treatment recommendations, or clinical assessments.")
                                    
                                    Text("The app records, organizes, and presents information provided by users, and, where authorized, compatible data sources from Apple Health. Any patterns, trends, associations, or correlations displayed are based on the available recorded data and are intended solely to support personal awareness and understanding.")
                                    
                                    Text("Correlations or patterns identified by the app do not establish causation, confirm food intolerance, identify medical conditions, or predict health outcomes. Results may be incomplete or inaccurate.")
                                    
                                    Text("The app is not a substitute for professional medical advice, diagnosis, or treatment. Always consult a qualified healthcare professional regarding medical concerns or changes to your health. Never disregard professional medical advice or delay seeking it because of information presented in this app.")
                                    
                                    Text("Use of Apple Health data is subject to the applicable permissions and Apple's terms and privacy policies.")
                                }
                            }
                            .padding(12)
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button {
                                        presentDisclaimer = false
                                    } label: {
                                        Image(systemName: "xmark")
                                    }
                                }
                            }
                        }
                        
                    }
                }
                
                // Credits
                Section("Credits") {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Food list derived from USDA Foundation Foods.")
                            .font(.subheadline)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Questions or concerns?")
                                .font(.subheadline.weight(.medium))
                            
                            Link(
                                "daemondevelopment@icloud.com",
                                destination: URL(string: "mailto:daemondevelopment@icloud.com")!
                            )
                            .font(.subheadline)
                            Text("Include your device model, iOS version, and steps to reproduce the problem. Please do not include personal or health information.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Text("Copyright © \(String(Calendar.current.component(.year, from: Date()))) Daemon Development. All Rights Reserved.")
                            .font(.subheadline)
                        
                        Text("Made with ❤️ in New York.")
                            .font(.subheadline)
                    }
                }
                .listRowSeparator(.hidden)
                .listSectionSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .navigationTitle("Settings")
        }
    }

    private func clearDataButton(
        title: String,
        icon: String,
        confirmationTitle: String,
        message: String,
        isPresented: Binding<Bool>,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: .destructive, action: {
            isPresented.wrappedValue = true
        }) {
            Label(title, systemImage: icon)
        }
        .foregroundStyle(.primary)
        .confirmationDialog(
            confirmationTitle,
            isPresented: isPresented,
            titleVisibility: .visible
        ) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive, action: action)
        } message: {
            Text(message)
        }
    }
}
