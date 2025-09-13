import SwiftUI
import AppKit

// Ultra-simple, guaranteed-working text field
struct WorkingTextField: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let onCommit: () -> Void
    let isMultiline: Bool
    
    init(_ placeholder: String = "", text: Binding<String>, multiline: Bool = false, onCommit: @escaping () -> Void = {}) {
        self.placeholder = placeholder
        self._text = text
        self.isMultiline = multiline
        self.onCommit = onCommit
    }
    
    func makeNSView(context: Context) -> NSView {
        if isMultiline {
            return makeTextView(context: context)
        } else {
            return makeTextField(context: context)
        }
    }
    
    private func makeTextField(context: Context) -> NSTextField {
        let textField = NSTextField()
        textField.delegate = context.coordinator
        textField.stringValue = text
        textField.placeholderString = placeholder
        textField.font = NSFont.systemFont(ofSize: 13)
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.isEditable = true
        textField.isSelectable = true
        textField.cell?.wraps = false
        textField.cell?.isScrollable = true
        textField.focusRingType = .default
        
        // Force it to be first responder capable
        DispatchQueue.main.async {
            textField.becomeFirstResponder()
        }
        
        return textField
    }
    
    private func makeTextView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        let textView = NSTextView()
        
        // Basic text view setup
        textView.delegate = context.coordinator
        textView.string = text
        textView.font = NSFont.systemFont(ofSize: 13)
        textView.isRichText = false
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.backgroundColor = NSColor.textBackgroundColor
        
        // Scroll view setup
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .bezelBorder
        
        // Force focus
        DispatchQueue.main.async {
            textView.becomeFirstResponder()
        }
        
        return scrollView
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        if isMultiline {
            if let scrollView = nsView as? NSScrollView,
               let textView = scrollView.documentView as? NSTextView {
                if textView.string != text {
                    textView.string = text
                }
            }
        } else {
            if let textField = nsView as? NSTextField {
                if textField.stringValue != text {
                    textField.stringValue = text
                }
            }
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, NSTextFieldDelegate, NSTextViewDelegate {
        let parent: WorkingTextField
        
        init(_ parent: WorkingTextField) {
            self.parent = parent
            super.init()
        }
        
        // MARK: - NSTextField Delegate
        func controlTextDidChange(_ obj: Notification) {
            if let textField = obj.object as? NSTextField {
                DispatchQueue.main.async {
                    self.parent.text = textField.stringValue
                }
            }
        }
        
        func controlTextDidEndEditing(_ obj: Notification) {
            DispatchQueue.main.async {
                self.parent.onCommit()
            }
        }
        
        // MARK: - NSTextView Delegate
        func textDidChange(_ notification: Notification) {
            if let textView = notification.object as? NSTextView {
                DispatchQueue.main.async {
                    self.parent.text = textView.string
                }
            }
        }
        
        func textDidEndEditing(_ notification: Notification) {
            DispatchQueue.main.async {
                self.parent.onCommit()
            }
        }
    }
}
