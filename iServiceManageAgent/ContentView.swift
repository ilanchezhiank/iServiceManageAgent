//
//  ContentView.swift
//  iServiceManageAgent
//
//  Created by Ilanchezhian Kuppusamy on 20/12/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var model = SystemMonitorViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                statusGroupBox
                systemDetailsGroupBox
                if let errorMessage = model.errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
            }
            .padding()
        }
        .frame(minWidth: 440, minHeight: 360)
        .navigationTitle("System Monitor")
        .onAppear { model.checkHelperStatus() }
    }

    private var statusGroupBox: some View {
        GroupBox("Helper daemon") {
            VStack(alignment: .leading, spacing: 10) {
                statusRow("Registered", enabled: model.helperRegistered)
                statusRow("Approved", enabled: model.helperApproved)
                HStack {
                    Button("Register") { model.updateRegistration(register: true) }
                        .disabled(model.helperRegistered)
                    Button("Unregister") { model.updateRegistration(register: false) }
                        .disabled(!model.helperRegistered)
                    Button("Check Status") { model.checkHelperStatus() }
                }
                .disabled(model.requesting)
                if model.helperRegistered && !model.helperApproved {
                    Button("Open Login Items Settings") {
                        model.openSettings()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
    }

    private var systemDetailsGroupBox: some View {
        GroupBox("System details") {
            VStack(alignment: .leading, spacing: 10) {
                if let details = model.details {
                    LabeledContent(
                        "Total storage",
                        value: bytes(details.totalBytes)
                    )
                    LabeledContent(
                        "Used storage",
                        value: bytes(details.usedBytes)
                    )
                    LabeledContent(
                        "Available storage",
                        value: bytes(details.availableBytes)
                    )
                    LabeledContent(
                        "Hardware UUID",
                        value: details.hardwareUUID ?? "Unavailable"
                    )
                    if let application = details.topCPUApplication {
                        LabeledContent(
                            "Top CPU application",
                            value: application.name
                        )
                        LabeledContent(
                            "CPU usage",
                            value: String(
                                format: "%.1f%%",
                                application.cpuPercent
                            )
                        )
                    } else {
                        LabeledContent(
                            "Top CPU application",
                            value: "Unavailable"
                        )
                    }
                } else {
                    Text("Request a snapshot from the helper.")
                        .foregroundStyle(.secondary)
                }
                Button(model.requesting ? "Requesting…" : "Request Details") {
                    Task { await model.requestDetails() }
                }
                .disabled(!model.helperApproved || model.requesting)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
    }

    private func statusRow(_ title: String, enabled: Bool) -> some View {
        HStack {
            Image(
                systemName: enabled ? "checkmark.square.fill" : "x.square.fill"
            )
            .foregroundStyle(enabled ? .green : .red)
            Text(title)
        }
    }

    private func bytes(_ value: UInt64) -> String {
        ByteCountFormatter.string(
            fromByteCount: Int64(clamping: value),
            countStyle: .file
        )
    }


}

#Preview {
    ContentView()
}
