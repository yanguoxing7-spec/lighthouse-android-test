set -e
cat >> sharkode-src/Phone/PhoneApp.swift <<'SWIFT'
import SwiftUI

// Self-hosted patch: AI chat inside Sharkode.
// Talks to the self-hosted gateway /v1/chat/* which forwards to the
// studio backend (Codex / agy / Claude) on the user's US server.

struct AIConversation: Decodable, Identifiable {
    let id: String
    let kind: String
    let title: String
    let status: String
    let quota_note: String?
    let last_message: String?
    let unread: Int?
}

struct AIMessage: Decodable, Identifiable {
    let id: Int
    let conversation_id: String
    let sender_id: String
    let sender_name: String?
    let role: String?
    let text: String
    let created_at: String?
}

private struct AIConversationsReply: Decodable { let conversations: [AIConversation] }
private struct AIMessagesReply: Decodable { let messages: [AIMessage] }
private struct AISendReply: Decodable { let typing: [String]? }

struct AIChatView: View {
    let account: CloudAccount
    @Environment(\.dismiss) private var dismiss
    @State private var conversations: [AIConversation] = []
    @State private var error = ""
    @State private var loading = true

    var body: some View {
        NavigationStack {
            Group {
                if loading && conversations.isEmpty {
                    ProgressView("连接服务器 AI…")
                } else if !error.isEmpty && conversations.isEmpty {
                    VStack(spacing: 12) {
                        Text(error).foregroundStyle(.secondary)
                        Button("重试") { Task { await load() } }
                    }.padding()
                } else {
                    List(conversations) { conv in
                        NavigationLink {
                            AIChatRoom(account: account, conversation: conv)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(conv.kind == "group" ? Color.indigo : Color.teal)
                                        .frame(width: 44, height: 44)
                                    Image(systemName: conv.kind == "group" ? "person.3.fill" : "sparkles")
                                        .foregroundStyle(.white)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(conv.title).font(.headline)
                                        Circle().fill(conv.status == "online" ? Color.green : Color.orange)
                                            .frame(width: 8, height: 8)
                                    }
                                    Text(conv.quota_note?.isEmpty == false ? conv.quota_note! : (conv.last_message ?? ""))
                                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                                if let unread = conv.unread, unread > 0 {
                                    Text("\(unread)").font(.caption.bold()).foregroundStyle(.white)
                                        .padding(.horizontal, 7).padding(.vertical, 3)
                                        .background(Color.red, in: Capsule())
                                }
                            }.padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("AI 聊天")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await load() } } label: { Image(systemName: "arrow.clockwise") }
                }
            }
            .task { await load() }
            .refreshable { await load() }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            let data = try await account.post("chat/conversations", data: Data("{}".utf8), timeout: 15)
            conversations = try JSONDecoder().decode(AIConversationsReply.self, from: data).conversations
            error = ""
        } catch let e {
            error = "连不上服务器 AI：\(e.localizedDescription)"
        }
    }
}

struct AIChatRoom: View {
    let account: CloudAccount
    let conversation: AIConversation
    @State private var messages: [AIMessage] = []
    @State private var draft = ""
    @State private var sending = false
    @State private var typing: [String] = []
    @State private var error = ""
    @FocusState private var focused: Bool

    private var lastID: Int { messages.last?.id ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(messages) { msg in
                            bubble(msg).id(msg.id)
                        }
                        if !typing.isEmpty {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.small)
                                Text("对方正在思考…").font(.footnote).foregroundStyle(.secondary)
                            }.padding(.horizontal, 4)
                        }
                    }.padding(14)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
            if !error.isEmpty {
                Text(error).font(.footnote).foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14)
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField(conversation.kind == "group" ? "发消息，@谁谁回…" : "给 \(conversation.title) 发消息…",
                          text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($focused)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(Color(uiColor: .secondarySystemFill), in: RoundedRectangle(cornerRadius: 18))
                Button {
                    Task { await send() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.system(size: 32))
                }
                .disabled(sending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.padding(10)
        }
        .navigationTitle(conversation.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await pollLoop() }
    }

    @ViewBuilder private func bubble(_ msg: AIMessage) -> some View {
        let mine = msg.sender_id == "user"
        HStack {
            if mine { Spacer(minLength: 48) }
            VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
                if !mine {
                    Text(msg.sender_name ?? msg.sender_id).font(.caption).foregroundStyle(.secondary)
                }
                Text(msg.text)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(mine ? Color.blue : Color(uiColor: .secondarySystemFill),
                                in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(mine ? Color.white : Color.primary)
                    .textSelection(.enabled)
            }
            if !mine { Spacer(minLength: 48) }
        }
    }

    private func fetch(after: Int) async throws -> [AIMessage] {
        let payload = try JSONEncoder().encode(["conversation_id": conversation.id,
                                                "after_id": String(after), "limit": "100"])
        // after_id/limit must be numbers for the gateway; rebuild manually.
        let body = Data("{\"conversation_id\":\"\(conversation.id)\",\"after_id\":\(after),\"limit\":100}".utf8)
        _ = payload
        let data = try await account.post("chat/messages", data: body, timeout: 15)
        return try JSONDecoder().decode(AIMessagesReply.self, from: data).messages
    }

    private func pollLoop() async {
        do {
            messages = try await fetch(after: 0)
            error = ""
        } catch let e {
            error = "加载失败：\(e.localizedDescription)"
        }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(3))
            if Task.isCancelled { break }
            do {
                let fresh = try await fetch(after: lastID)
                if !fresh.isEmpty {
                    let known = Set(messages.map(\.id))
                    messages += fresh.filter { !known.contains($0.id) }
                    if fresh.contains(where: { $0.sender_id != "user" }) { typing = [] }
                }
            } catch { /* keep polling quietly */ }
        }
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !sending else { return }
        sending = true
        defer { sending = false }
        do {
            let payload: [String: String] = ["conversation_id": conversation.id, "text": text]
            let data = try await account.post("chat/send", data: JSONEncoder().encode(payload), timeout: 20)
            let reply = try? JSONDecoder().decode(AISendReply.self, from: data)
            typing = reply?.typing ?? []
            draft = ""
            error = ""
            let fresh = try await fetch(after: lastID)
            let known = Set(messages.map(\.id))
            messages += fresh.filter { !known.contains($0.id) }
        } catch let e {
            error = "发送失败：\(e.localizedDescription)"
        }
    }
}

SWIFT
python3 - <<'PY'
import pathlib
p=pathlib.Path('sharkode-src/Phone/PhoneApp.swift');s=p.read_text()
a='    private var pinned: Bool { model.target?.isDisplay == false }'
assert s.count(a)==1, 'anchor1'
s=s.replace(a,a+'\n    @State private var showAIChat = false')
b='        .alert("配置 Skydive"'
assert s.count(b)==1, 'anchor2'
inject='''        .overlay(alignment:.bottomLeading) {
            if model.account != nil {
                Button { showAIChat = true } label: {
                    HStack(spacing:6) {
                        Image(systemName:"bubble.left.and.bubble.right.fill")
                        Text("AI 聊天").font(.subheadline.bold())
                    }.padding(.horizontal,14).padding(.vertical,10)
                    .background(Color.indigo,in:Capsule()).foregroundStyle(.white)
                    .shadow(radius:6,y:2)
                }.padding(.leading,16).padding(.bottom,84)
            }
        }
        .sheet(isPresented:$showAIChat) {
            if let account = model.account { AIChatView(account:account) }
        }
'''
s=s.replace(b,inject+b)
p.write_text(s);print('AI chat patched')
PY
