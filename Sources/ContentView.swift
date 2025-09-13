import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var redditAPI = RedditAPI()
    @StateObject private var subredditManager = SubredditManager()
    @StateObject private var oauthServer = OAuthServer()
    
    @State private var postTitle = ""
    @State private var postContent = ""
    @State private var postURL = ""
    @State private var selectedImage: NSImage?
    @State private var selectedImageURL: URL?
    @State private var newSubredditName = ""
    
    @State private var isPosting = false
    @State private var isAuthenticating = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    @State private var postResults: [PostResult] = []
    @State private var windowIsActive = false
    
    // Import/Export state
    @State private var showingImportDialog = false
    @State private var showingExportDialog = false
    @State private var importText = ""
    @State private var exportText = ""
    @State private var importFormat: ImportFormat = .textList
    @State private var exportFormat: ExportFormat = .textList
    
    enum ImportFormat: String, CaseIterable {
        case textList = "Text List"
        case json = "JSON"
        
        var description: String {
            switch self {
            case .textList: return "One subreddit per line"
            case .json: return "JSON format with selections"
            }
        }
    }
    
    enum ExportFormat: String, CaseIterable {
        case textList = "Text List"
        case json = "JSON"
        
        var description: String {
            switch self {
            case .textList: return "Simple list of subreddit names"
            case .json: return "JSON format preserving selections"
            }
        }
    }
    
    @FocusState private var focusedField: FocusableField?
    
    enum FocusableField {
        case subredditName
        case postTitle
        case postContent
        case postURL
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Main content
            HStack(spacing: 0) {
                // Left sidebar - Subreddit management
                subredditSidebarView
                    .frame(width: 300)
                
                Divider()
                
                // Right panel - Post creation
                postCreationView
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(minWidth: 1000, minHeight: 700)
        .alert(alertTitle, isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
        .onDisappear {
            oauthServer.stopServer()
        }
        .onAppear {
            // Force window to become key and activate
            activateWindow()
            
            // Set initial focus to help with text field responsiveness
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                focusedField = .subredditName
            }
        }
        .onTapGesture {
            // When user clicks anywhere in the app, make sure window is active
            activateWindow()
        }
        .sheet(isPresented: $showingImportDialog) {
            importDialogView
        }
        .sheet(isPresented: $showingExportDialog) {
            exportDialogView
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            Text("Reddit Poster")
                .font(.title)
                .fontWeight(.bold)
            
            if windowIsActive {
                Text("● ACTIVE")
                    .font(.caption)
                    .foregroundColor(.green)
                    .padding(.leading, 4)
            }
            
            Spacer()
            
            if redditAPI.isAuthenticated {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Connected")
                            .font(.headline)
                            .foregroundColor(.green)
                        
                        if redditAPI.username != nil {
                            Text("u/\(redditAPI.username!)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Button("Disconnect") {
                        redditAPI.clearToken()
                        postResults.removeAll()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            } else {
                Button(isAuthenticating ? "Authenticating..." : "Connect to Reddit") {
                    authenticateWithReddit()
                }
                .buttonStyle(.borderedProminent)
                .disabled(isAuthenticating)
            }
        }
        .padding()
        .background(Color(.windowBackgroundColor))
    }
    
    // MARK: - Subreddit Sidebar
    
    private var subredditSidebarView: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Target Subreddits")
                    .font(.headline)
                
                Text("Add subreddits where you want to post")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Add subreddit section
            VStack(spacing: 8) {
                TextField("Enter subreddit name (e.g., 'funny')", text: $newSubredditName)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .subredditName)
                    .onSubmit {
                        addSubreddit()
                    }
                    .onTapGesture {
                        activateWindow()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            focusedField = .subredditName
                        }
                    }
                
                HStack {
                    Button("Add Subreddit") {
                        addSubreddit()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newSubredditName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    
                    Button("📁") {
                        importFromFile()
                    }
                    .buttonStyle(.bordered)
                    .help("Import from file")
                    
                    Spacer()
                }
            }
            
            Divider()
            
            // Subreddit list
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Your Subreddits (\(subredditManager.subreddits.count))")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Spacer()
                    
                    if !subredditManager.subreddits.isEmpty {
                        Menu {
                            Button("Select All") {
                                subredditManager.selectAll()
                            }
                            Button("Deselect All") {
                                subredditManager.deselectAll()
                            }
                            Divider()
                            Button("Export List...") {
                                showingExportDialog = true
                            }
                            Button("Import List...") {
                                showingImportDialog = true
                            }
                            Divider()
                            Button("Clear All", role: .destructive) {
                                subredditManager.clearAll()
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button("Import List...") {
                            showingImportDialog = true
                        }
                        .buttonStyle(.plain)
                        .font(.caption)
                    }
                }
                
                if subredditManager.subreddits.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "plus.circle.dashed")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        
                        Text("No subreddits added yet")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("Add some subreddits above to get started")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            ForEach(subredditManager.subreddits) { subreddit in
                                SubredditRow(
                                    subreddit: subreddit,
                                    onToggle: { subredditManager.toggleSelection(for: subreddit) },
                                    onDelete: { subredditManager.removeSubreddit(subreddit) }
                                )
                            }
                        }
                    }
                    .frame(maxHeight: 300)
                }
                
                if subredditManager.hasSelectedSubreddits {
                    Text("\(subredditManager.selectedSubreddits.count) subreddit(s) selected for posting")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.top, 4)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.controlBackgroundColor))
    }
    
    // MARK: - Post Creation View
    
    private var postCreationView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Create Post")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Fill in the details for your Reddit post")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                // Post title
                VStack(alignment: .leading, spacing: 8) {
                    Label("Post Title", systemImage: "textformat")
                        .font(.headline)
                    
                    TextField("Enter your post title...", text: $postTitle)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .postTitle)
                        .onTapGesture {
                            activateWindow()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                focusedField = .postTitle
                            }
                        }
                }
                
                // Post URL (optional)
                VStack(alignment: .leading, spacing: 8) {
                    Label("Link URL (Optional)", systemImage: "link")
                        .font(.headline)
                    
                    Text("Add a link to create a link post with body text")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    TextField("Enter URL (e.g., https://example.com)...", text: $postURL)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .postURL)
                        .onTapGesture {
                            activateWindow()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                focusedField = .postURL
                            }
                        }
                }
                
                // Post content
                VStack(alignment: .leading, spacing: 8) {
                    Label("Post Content", systemImage: "doc.text")
                        .font(.headline)
                    
                    Text("Write your post content (body text for text posts, or additional text for link/image posts)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    TextEditor(text: $postContent)
                        .font(.body)
                        .frame(minHeight: 120)
                        .focused($focusedField, equals: .postContent)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.separatorColor), lineWidth: 1)
                        )
                        .overlay(
                            Group {
                                if postContent.isEmpty {
                                    Text("Write your post content here...")
                                        .foregroundColor(.secondary)
                                        .allowsHitTesting(false)
                                        .padding(.top, 8)
                                        .padding(.leading, 5)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                }
                            }
                        )
                        .onTapGesture {
                            activateWindow()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                focusedField = .postContent
                            }
                        }
                }
                
                // Image upload
                VStack(alignment: .leading, spacing: 8) {
                    Label("Image (Optional)", systemImage: "photo")
                        .font(.headline)
                    
                    imageUploadSection
                }
                
                // Post results
                if !postResults.isEmpty {
                    postResultsSection
                }
                
                Spacer(minLength: 20)
                
                // Submit button
                submitSection
            }
            .padding()
        }
    }
    
    private var imageUploadSection: some View {
        VStack(spacing: 12) {
            if let selectedImage = selectedImage {
                HStack(alignment: .top, spacing: 12) {
                    Image(nsImage: selectedImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 200, maxHeight: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.separatorColor), lineWidth: 1)
                        )
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(selectedImageURL?.lastPathComponent ?? "Selected Image")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("Image ready for upload")
                            .font(.caption)
                            .foregroundColor(.green)
                        
                        Button("Remove Image") {
                            self.selectedImage = nil
                            self.selectedImageURL = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color(.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                Button {
                    selectImage()
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Choose Image")
                    }
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    private var postResultsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Post Results", systemImage: "list.bullet.clipboard")
                .font(.headline)
            
            VStack(spacing: 4) {
                ForEach(postResults, id: \.subreddit) { result in
                    PostResultRow(result: result)
                }
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
    
    private var submitSection: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if isPostValid {
                        Text("Ready to post!")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                        
                        Text("Will post to \(subredditManager.selectedSubreddits.count) subreddit(s)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Please complete the required fields")
                            .font(.subheadline)
                            .foregroundColor(.orange)
                        
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Button(isPosting ? "Posting..." : "Submit Posts") {
                    submitPosts()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isPostValid || isPosting || !redditAPI.isAuthenticated)
                .controlSize(.large)
            }
            
            if isPosting {
                ProgressView("Posting to \(subredditManager.selectedSubreddits.count) subreddit(s)...")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Computed Properties
    
    private var isPostValid: Bool {
        let hasTitle = !postTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasContent = !postContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasURL = !postURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasImage = selectedImage != nil
        let hasSelectedSubreddits = subredditManager.hasSelectedSubreddits
        
        // Valid if has title and (content OR URL OR image) and selected subreddits
        let hasContentOfAnyType = hasContent || hasURL || hasImage
        
        return hasTitle && hasContentOfAnyType && hasSelectedSubreddits
    }
    
    private var validationMessage: String {
        if !redditAPI.isAuthenticated {
            return "Please connect to Reddit first"
        } else if postTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Title is required"
        } else if postContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && postURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedImage == nil {
            return "Content, URL, or image is required"
        } else if !subredditManager.hasSelectedSubreddits {
            return "Select at least one subreddit"
        } else {
            return ""
        }
    }
    
    // MARK: - Methods
    
    private func addSubreddit() {
        subredditManager.addSubreddit(newSubredditName)
        newSubredditName = ""
    }
    
    private func selectImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg, .png, .gif, .tiff, .bmp, .webP]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "Select Image for Reddit Post"
        
        if panel.runModal() == .OK {
            if let url = panel.url,
               let image = NSImage(contentsOf: url) {
                selectedImage = image
                selectedImageURL = url
            }
        }
    }
    
    private func authenticateWithReddit() {
        guard let authURL = redditAPI.getAuthURL() else {
            showAlert("Error", "Failed to create authentication URL")
            return
        }
        
        isAuthenticating = true
        
        oauthServer.startServer { authCode in
            if let code = authCode {
                Task {
                    do {
                        try await self.redditAPI.exchangeCodeForToken(code)
                        await MainActor.run {
                            self.isAuthenticating = false
                        }
                    } catch {
                        await MainActor.run {
                            self.showAlert("Authentication Failed", error.localizedDescription)
                            self.isAuthenticating = false
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.showAlert("Authentication Failed", "Failed to get authorization code")
                    self.isAuthenticating = false
                }
            }
        }
        
        NSWorkspace.shared.open(authURL)
    }
    
    private func submitPosts() {
        guard redditAPI.isAuthenticated && isPostValid else { return }
        
        isPosting = true
        postResults.removeAll()
        
        let title = postTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let content = postContent.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = postURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let selectedSubreddits = subredditManager.selectedSubreddits
        
        Task {
            var results: [PostResult] = []
            
            for subreddit in selectedSubreddits {
                do {
                    let response: SubmissionResponse
                    
                    // Determine post type and submit accordingly
                    if let imageURL = selectedImageURL {
                        // Image post (uploads to Imgur and creates link post)
                        do {
                            response = try await redditAPI.submitImagePost(
                                to: subreddit.name,
                                title: title,
                                imageURL: imageURL,
                                text: content
                            )
                        } catch {
                            // Fallback to text post if image upload fails
                            let fallbackText = if content.isEmpty {
                                "[Image upload failed - posting as text only]"
                            } else {
                                "\(content)\n\n[Note: Image upload failed, posted as text only]"
                            }
                            
                            response = try await redditAPI.submitPost(
                                to: subreddit.name,
                                title: title,
                                text: fallbackText
                            )
                        }
                    } else if !url.isEmpty {
                        // Link post (with optional body text)
                        response = try await redditAPI.submitLinkPost(
                            to: subreddit.name,
                            title: title,
                            url: url,
                            text: content
                        )
                    } else {
                        // Text post
                        response = try await redditAPI.submitPost(
                            to: subreddit.name,
                            title: title,
                            text: content
                        )
                    }
                    
                    if let data = response.json.data, let url = data.url {
                        results.append(PostResult(
                            subreddit: subreddit.name,
                            success: true,
                            message: "Posted successfully",
                            url: url
                        ))
                    } else {
                        results.append(PostResult(
                            subreddit: subreddit.name,
                            success: false,
                            message: "Unknown error occurred"
                        ))
                    }
                } catch {
                    // Check if it's an authentication error
                    if let redditError = error as? RedditError {
                        switch redditError {
                        case .authenticationFailed(_):
                            // Handle authentication failure specially
                            results.append(PostResult(
                                subreddit: subreddit.name,
                                success: false,
                                message: "Authentication expired - please log in again"
                            ))
                            
                            // Break early if authentication failed
                            await MainActor.run {
                                self.postResults = results
                                self.isPosting = false
                                self.showAlert(
                                    "Authentication Required", 
                                    "Your Reddit login has expired. Please authenticate again to continue posting."
                                )
                            }
                            return
                        default:
                            results.append(PostResult(
                                subreddit: subreddit.name,
                                success: false,
                                message: error.localizedDescription
                            ))
                        }
                    } else {
                        results.append(PostResult(
                            subreddit: subreddit.name,
                            success: false,
                            message: error.localizedDescription
                        ))
                    }
                }
            }
            
            await MainActor.run {
                self.postResults = results
                self.isPosting = false
                
                let successCount = results.filter { $0.success }.count
                let totalCount = results.count
                
                if successCount == totalCount {
                    self.showAlert("Success!", "Posted to all \(totalCount) subreddit(s) successfully!")
                } else if successCount > 0 {
                    self.showAlert("Partial Success", "Posted to \(successCount) out of \(totalCount) subreddit(s). Check results for details.")
                } else {
                    self.showAlert("Failed", "All posts failed. Check results for details.")
                }
            }
        }
    }
    
    private func showAlert(_ title: String, _ message: String) {
        alertTitle = title
        alertMessage = message
        showingAlert = true
    }
    
    private func activateWindow() {
        DispatchQueue.main.async {
            // Force the app and window to become active
            NSApp.activate(ignoringOtherApps: true)
            
            if let window = NSApp.mainWindow ?? NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
                window.makeMain()
                
                // Force the window to accept first responder
                window.makeFirstResponder(window.contentView)
                
                self.windowIsActive = true
            }
        }
    }
    
    // MARK: - Import/Export Functions
    
    private func performImport() {
        let result = if importFormat == .json {
            subredditManager.importFromJSON(importText)
        } else {
            subredditManager.importFromTextList(importText)
        }
        
        showAlert(result.success ? "Import Success" : "Import Failed", result.message)
        
        if result.success {
            showingImportDialog = false
            importText = ""
        }
    }
    
    private func generateExportText() {
        exportText = if exportFormat == .json {
            subredditManager.exportToJSON() ?? "Error generating JSON"
        } else {
            subredditManager.exportToTextList()
        }
    }
    
    private func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
    
    private func exportToFile() {
        let panel = NSSavePanel()
        panel.title = "Save Subreddit List"
        
        // Set filename and allowed types based on format
        if exportFormat == .json {
            panel.nameFieldStringValue = "subreddits.json"
            panel.allowedContentTypes = [.json]
        } else {
            panel.nameFieldStringValue = "subreddits.txt"
            panel.allowedContentTypes = [.plainText]
        }
        
        panel.canCreateDirectories = true
        
        if panel.runModal() == .OK {
            guard let url = panel.url else { return }
            
            do {
                try exportText.write(to: url, atomically: true, encoding: .utf8)
                showAlert(
                    "Export Successful", 
                    "Subreddit list (\(subredditManager.subreddits.count) subreddits) saved to \(url.lastPathComponent)"
                )
            } catch {
                showAlert("Export Failed", "Could not save file: \(error.localizedDescription)")
            }
        }
    }
    
    private func importFromFile() {
        let panel = NSOpenPanel()
        panel.title = "Import Subreddit List"
        panel.allowedContentTypes = [.json, .plainText]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        
        if panel.runModal() == .OK {
            guard let url = panel.url else { return }
            
            do {
                let content = try String(contentsOf: url, encoding: .utf8)
                
                // Determine format based on file extension or content
                let isJSON = url.pathExtension.lowercased() == "json" || content.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("[")
                
                let result = if isJSON {
                    subredditManager.importFromJSON(content)
                } else {
                    subredditManager.importFromTextList(content)
                }
                
                showAlert(result.success ? "Import Successful" : "Import Failed", result.message)
                
                if result.success {
                    showingImportDialog = false
                    importText = ""
                }
                
            } catch {
                showAlert("Import Failed", "Could not read file: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Import Dialog View
    
    private var importDialogView: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Import Subreddit List")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Import subreddits from a saved list. Duplicates will be automatically skipped.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Format picker section
            VStack(alignment: .leading, spacing: 12) {
                Text("Import Format")
                    .font(.headline)
                
                Picker("Format", selection: $importFormat) {
                    ForEach(ImportFormat.allCases, id: \.self) { format in
                        Text(format.rawValue).tag(format)
                    }
                }
                .pickerStyle(.segmented)
                
                // Format description
                Text(importFormat.description)
                    .font(.caption)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            
            // Import method selection
            VStack(alignment: .leading, spacing: 16) {
                Text("Import Method")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 12) {
                    // File import option
                    HStack {
                        Button("📁 Choose File...") {
                            importFromFile()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        
                        Text("Recommended - Select a .json or .txt file")
                            .font(.caption)
                            .foregroundColor(.blue)
                        
                        Spacer()
                    }
                    
                    // Divider with OR
                    HStack {
                        VStack { Divider() }
                        Text("OR")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                        VStack { Divider() }
                    }
                }
            }
            
            // Text input section
            VStack(alignment: .leading, spacing: 12) {
                Text("Or paste your subreddit list here:")
                    .font(.headline)
                
                TextEditor(text: $importText)
                    .font(.monospaced(.body)())
                    .frame(minHeight: 250)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color(.separatorColor), lineWidth: 1)
                    )
                    .overlay(
                        Group {
                            if importText.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Example:")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(.secondary)
                                    
                                    Text(importFormat == .textList ? 
                                         "funny\naskreddit\npics\nprogramming\ngaming" : 
                                         "[\n  {\"name\": \"funny\", \"isSelected\": true},\n  {\"name\": \"askreddit\", \"isSelected\": false},\n  {\"name\": \"pics\", \"isSelected\": true}\n]")
                                        .font(.monospaced(.caption)())
                                        .foregroundColor(.secondary)
                                }
                                .allowsHitTesting(false)
                                .padding(.top, 12)
                                .padding(.leading, 8)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            }
                        }
                    )
            }
            
            Spacer(minLength: 8)
            
            // Button section
            HStack(spacing: 12) {
                Button("Cancel") {
                    showingImportDialog = false
                    importText = ""
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                
                Spacer()
                
                Button("Import Subreddits") {
                    performImport()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(32)
        .frame(width: 700, height: 750)
    }
    
    // MARK: - Export Dialog View
    
    private var exportDialogView: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Export Subreddit List")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Export your subreddit list (\(subredditManager.subreddits.count) subreddits) to save or share with others.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Format picker section
            VStack(alignment: .leading, spacing: 12) {
                Text("Export Format")
                    .font(.headline)
                
                Picker("Format", selection: $exportFormat) {
                    ForEach(ExportFormat.allCases, id: \.self) { format in
                        Text(format.rawValue).tag(format)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: exportFormat) { _ in
                    generateExportText()
                }
                
                // Format description
                Text(exportFormat.description)
                    .font(.caption)
                    .foregroundColor(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            
            // Text output section
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Generated export data:")
                        .font(.headline)
                    
                    Spacer()
                    
                    Text("\(exportText.count) characters")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                ScrollView {
                    TextEditor(text: $exportText)
                        .font(.monospaced(.body)())
                        .frame(minHeight: 300)
                        .disabled(true)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(.separatorColor), lineWidth: 1)
                )
                .background(Color(.textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            // Info section
            if !subredditManager.subreddits.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    
                    Text(exportFormat == .json ? 
                         "JSON format preserves your selection states for each subreddit." :
                         "Text format exports just the subreddit names, one per line.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            Spacer(minLength: 16)
            
            // Button section
            HStack(spacing: 12) {
                Button("Close") {
                    showingExportDialog = false
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                
                Spacer()
                
                Button("📋 Copy to Clipboard") {
                    copyToClipboard(exportText)
                    showAlert("Copied!", "Subreddit list copied to clipboard")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(exportText.isEmpty)
                
                Button("💾 Save as File...") {
                    exportToFile()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(exportText.isEmpty)
            }
        }
        .padding(32)
        .frame(width: 650, height: 700)
        .onAppear {
            generateExportText()
        }
    }
}

// MARK: - Supporting Views

struct SubredditRow: View {
    let subreddit: SubredditItem
    let onToggle: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                HStack(spacing: 8) {
                    Image(systemName: subreddit.isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(subreddit.isSelected ? .blue : .secondary)
                        .font(.system(size: 16))
                    
                    Text("r/\(subreddit.name)")
                        .foregroundColor(.primary)
                        .font(.system(.body, design: .monospaced))
                }
            }
            .buttonStyle(.plain)
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(subreddit.isSelected ? Color.blue.opacity(0.1) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(subreddit.isSelected ? Color.blue.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}

struct PostResultRow: View {
    let result: PostResult
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(result.success ? .green : .red)
                .font(.system(size: 16))
            
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("r/\(result.subreddit)")
                        .font(.system(.subheadline, design: .monospaced))
                        .fontWeight(.medium)
                    
                    Spacer()
                    
                    if result.success, let url = result.url {
                        Button("View") {
                            if let url = URL(string: url) {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                    }
                }
                
                Text(result.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PostResult {
    let subreddit: String
    let success: Bool
    let message: String
    let url: String?
    
    init(subreddit: String, success: Bool, message: String, url: String? = nil) {
        self.subreddit = subreddit
        self.success = success
        self.message = message
        self.url = url
    }
}

#Preview {
    ContentView()
}