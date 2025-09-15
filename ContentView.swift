//
//  ContentView.swift
//
//
//  Created by Олеся Лыжина on 16.09.2025.
//

import SwiftUI
import Observation

struct Task: Identifiable, Codable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    
    init(id: UUID = UUID(), title: String, isCompleted: Bool) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }
}

@Observable
class TaskViewModel {
    var tasks: [Task] = [] {
            didSet {
                saveTasks()
            }
        }
    
    private let filename = "tasks.json"
        
        init() {
            loadTasks()
        }
    
    func addTask(title: String) {
        tasks.append(Task(title: title, isCompleted: false))
    }
    
    func toggleCompletion(for task: Task) {
        if let index = tasks.firstIndex (where: { $0.id == task.id }){
            tasks[index].isCompleted.toggle()
        }
    }
    
    func deleteTask(at offsets: IndexSet) {
        tasks.remove(atOffsets: offsets)
    }
    
    func updateTask(_ task: Task) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        }
    }
    
    private func getDocumentsDirectory() -> URL {
            let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
            return paths[0]
        }
        
        private func getFileURL() -> URL {
            return getDocumentsDirectory().appendingPathComponent(filename)
        }
        
        func saveTasks() {
            do {
                let data = try JSONEncoder().encode(tasks)
                try data.write(to: getFileURL(), options: [.atomic, .completeFileProtection])
                print("Tasks saved successfully")
            } catch {
                print("Failed to save tasks: \(error)")
            }
        }
        
        func loadTasks() {
            let fileURL = getFileURL()
            guard FileManager.default.fileExists(atPath: fileURL.path) else {
                print("No saved tasks found")
                return
            }
            
            do {
                let data = try Data(contentsOf: fileURL)
                tasks = try JSONDecoder().decode([Task].self, from: data)
                print("Tasks loaded successfully: \(tasks.count) items")
            } catch {
                print("Failed to load tasks: \(error)")
            }
        }
}

extension TaskViewModel {
    
    func exportTasks() -> URL? {
        do {
            let data = try JSONEncoder().encode(tasks)
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let fileName = "ToDoList_\(formatter.string(from: Date())).json"
            let fileURL = FileManager.default
                .urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(fileName)
            
            try data.write(to: fileURL)
            print("Экспортирован файл: \(fileURL)")
            return fileURL
        } catch {
            print("Ошибка экспорта: \(error)")
            return nil
        }
    }
    
    // Импорт: загружает задачи из внешнего файла
    func importTasks(from fileURL: URL) {
        do {
            let data = try Data(contentsOf: fileURL)
            let importedTasks = try JSONDecoder().decode([Task].self, from: data)
            tasks = importedTasks
            print("Импортировано \(importedTasks.count) задач")
        } catch {
            print("Ошибка импорта: \(error)")
        }
    }
}

struct ExportButton: UIViewControllerRepresentable {
    let fileURL: URL
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let activityVC = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        return activityVC
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ImportDocumentPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onFilePicked: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let documentPicker = UIDocumentPickerViewController(forOpeningContentTypes: [.json])
        documentPicker.delegate = context.coordinator
        return documentPicker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: ImportDocumentPicker
        
        init(_ parent: ImportDocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let selectedFileURL = urls.first else { return }
            parent.onFilePicked(selectedFileURL)
            parent.isPresented = false
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.isPresented = false
        }
    }
}



struct EditTaskView: View {
    @Binding var task: Task
    @Environment(\.dismiss) private var dismiss
    
    var onSave: () -> Void = {}
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("Task title", text: $task.title)
                    .textFieldStyle(.roundedBorder)
            }
            .navigationTitle("Edit Task")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        if !task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            onSave()
                            dismiss()
                        }
                    }
                    .bold()
                    .disabled(task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct ContentView: View {
    @State private var viewModel = TaskViewModel()
    @State private var newTaskTitle: String = ""
    @State private var isPresentingEditSheet = false
    @State private var editingTask: Task? = nil
    
    @State private var isShowingExportSheet = false
    @State private var exportedFileURL: URL? = nil
    @State private var isShowingImportPicker = false
        
        var body: some View {
            NavigationStack {
                VStack {
                    HStack {
                        TextField("Enter new task", text: $newTaskTitle)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            guard !newTaskTitle.isEmpty else { return }
                            viewModel.addTask(title: newTaskTitle)
                            newTaskTitle = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title)
                        }
                        .buttonStyle(.borderless)
                        .tint(.blue)
                    }
                    .padding()
                    
                    List {
                        ForEach(viewModel.tasks) { task in
                            HStack {
                                Button {
                                    isPresentingEditSheet = true
                                    editingTask = task
                                } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.borderless)
                                .tint(.blue)
                                
                                Text(task.title)
                                    .strikethrough(task.isCompleted)
                                    .foregroundStyle(task.isCompleted ? .gray : .primary)
                                
                                Spacer()
                                
                                Button {
                                    viewModel.toggleCompletion(for: task)
                                } label: {
                                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(.borderless)
                                .tint(task.isCompleted ? .green : .gray)
                            }
                        }
                        .onDelete(perform: viewModel.deleteTask)
                    }
                }
                .navigationTitle("To Do List")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        HStack(spacing: 12) {
                            Button("Save") {
                                if let fileURL = viewModel.exportTasks() {
                                    exportedFileURL = fileURL
                                    isShowingExportSheet = true
                                }
                            }
                            .tint(.blue)
                            
                            Button("Download") {
                                isShowingImportPicker = true
                            }
                            .tint(.blue)
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        EditButton()
                    }
                }
                .sheet(isPresented: $isPresentingEditSheet) {
                    if let task = editingTask {
                        EditTaskView(task: Binding(
                            get: { task },
                            set: { newValue in
                                editingTask = newValue
                            }
                        )) {
                            viewModel.updateTask(task)
                        }
                        .presentationDetents([.medium])
                    }
                }
                .sheet(isPresented: $isShowingExportSheet, onDismiss: {
                    exportedFileURL = nil
                }) {
                    if let url = exportedFileURL {
                        ExportButton(fileURL: url)
                    }
                }
                .sheet(isPresented: $isShowingImportPicker) {
                    ImportDocumentPicker(isPresented: $isShowingImportPicker) { fileURL in
                        viewModel.importTasks(from: fileURL)
                    }
                }
            }
        }
    }

#Preview {
    ContentView()
}
