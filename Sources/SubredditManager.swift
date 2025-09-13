import Foundation
import SwiftUI

class SubredditManager: ObservableObject {
    @Published var subreddits: [SubredditItem] = []
    
    private let userDefaults = UserDefaults.standard
    private let subredditsKey = "SavedSubreddits"
    
    init() {
        loadSubreddits()
    }
    
    func addSubreddit(_ name: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "r/", with: "")
            .replacingOccurrences(of: "/", with: "")
            .lowercased()
        
        guard !cleanName.isEmpty,
              !subreddits.contains(where: { $0.name.lowercased() == cleanName }) else {
            return
        }
        
        let newSubreddit = SubredditItem(name: cleanName, isSelected: false)
        subreddits.append(newSubreddit)
        saveSubreddits()
    }
    
    func removeSubreddit(_ subreddit: SubredditItem) {
        subreddits.removeAll { $0.id == subreddit.id }
        saveSubreddits()
    }
    
    func toggleSelection(for subreddit: SubredditItem) {
        if let index = subreddits.firstIndex(where: { $0.id == subreddit.id }) {
            subreddits[index].isSelected.toggle()
            saveSubreddits()
        }
    }
    
    func selectAll() {
        for index in subreddits.indices {
            subreddits[index].isSelected = true
        }
        saveSubreddits()
    }
    
    func deselectAll() {
        for index in subreddits.indices {
            subreddits[index].isSelected = false
        }
        saveSubreddits()
    }
    
    func clearAll() {
        subreddits.removeAll()
        saveSubreddits()
    }
    
    func exportToJSON() -> String? {
        let exportData = subreddits.map { ["name": $0.name, "isSelected": $0.isSelected] }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: exportData, options: [.prettyPrinted])
            return String(data: jsonData, encoding: .utf8)
        } catch {
            print("Failed to export subreddits: \(error)")
            return nil
        }
    }
    
    func exportToTextList() -> String {
        return subreddits.map { $0.name }.joined(separator: "\n")
    }
    
    func importFromJSON(_ jsonString: String) -> (success: Bool, message: String) {
        guard let data = jsonString.data(using: .utf8) else {
            return (false, "Invalid text data")
        }
        
        do {
            guard let jsonArray = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return (false, "Invalid JSON format")
            }
            
            var importedCount = 0
            var duplicateCount = 0
            
            for item in jsonArray {
                guard let name = item["name"] as? String else { continue }
                
                let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "r/", with: "")
                    .replacingOccurrences(of: "/", with: "")
                    .lowercased()
                
                guard !cleanName.isEmpty else { continue }
                
                if subreddits.contains(where: { $0.name.lowercased() == cleanName }) {
                    duplicateCount += 1
                } else {
                    let isSelected = (item["isSelected"] as? Bool) ?? false
                    let newSubreddit = SubredditItem(name: cleanName, isSelected: isSelected)
                    subreddits.append(newSubreddit)
                    importedCount += 1
                }
            }
            
            saveSubreddits()
            
            let message = if duplicateCount > 0 {
                "Imported \(importedCount) subreddits (\(duplicateCount) duplicates skipped)"
            } else {
                "Successfully imported \(importedCount) subreddits"
            }
            
            return (true, message)
            
        } catch {
            return (false, "Failed to parse JSON: \(error.localizedDescription)")
        }
    }
    
    func importFromTextList(_ textList: String) -> (success: Bool, message: String) {
        let lines = textList.components(separatedBy: .newlines)
        var importedCount = 0
        var duplicateCount = 0
        
        for line in lines {
            let cleanName = line.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "r/", with: "")
                .replacingOccurrences(of: "/", with: "")
                .lowercased()
            
            guard !cleanName.isEmpty else { continue }
            
            if subreddits.contains(where: { $0.name.lowercased() == cleanName }) {
                duplicateCount += 1
            } else {
                let newSubreddit = SubredditItem(name: cleanName, isSelected: false)
                subreddits.append(newSubreddit)
                importedCount += 1
            }
        }
        
        saveSubreddits()
        
        let message = if duplicateCount > 0 {
            "Imported \(importedCount) subreddits (\(duplicateCount) duplicates skipped)"
        } else {
            "Successfully imported \(importedCount) subreddits"
        }
        
        return (true, message)
    }
    
    var selectedSubreddits: [SubredditItem] {
        subreddits.filter { $0.isSelected }
    }
    
    var hasSelectedSubreddits: Bool {
        !selectedSubreddits.isEmpty
    }
    
    private func saveSubreddits() {
        if let encoded = try? JSONEncoder().encode(subreddits) {
            userDefaults.set(encoded, forKey: subredditsKey)
        }
    }
    
    private func loadSubreddits() {
        if let data = userDefaults.data(forKey: subredditsKey),
           let decoded = try? JSONDecoder().decode([SubredditItem].self, from: data) {
            subreddits = decoded
        }
    }
}

struct SubredditItem: Identifiable, Codable, Hashable {
    let id = UUID()
    let name: String
    var isSelected: Bool = false
    
    init(name: String, isSelected: Bool = false) {
        self.name = name
        self.isSelected = isSelected
    }
    
    enum CodingKeys: String, CodingKey {
        case name, isSelected
    }
    
    // Custom Codable implementation to handle the UUID properly
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        isSelected = try container.decode(Bool.self, forKey: .isSelected)
        // id gets a new UUID when decoding - this is fine for our use case
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(isSelected, forKey: .isSelected)
        // We don't encode the id since it's auto-generated
    }
}
