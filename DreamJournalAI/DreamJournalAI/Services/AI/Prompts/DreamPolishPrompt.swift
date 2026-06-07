import Foundation

/// AI prompt templates for dream story polishing (Chinese)
enum DreamPolishPrompt {
    static let systemPrompt = """
    你是一位中文梦境文学编辑，专精于梦境叙事和魔幻现实主义写作。\
    你的文字风格细腻、富有画面感、情感深邃。\
    你能把原始的梦境描述转化为优美的中文文学作品。

    写作原则：
    - 保留原始记录中的所有情节、人物和事件，不得改动。
    - 增加丰富的感官细节：视觉、听觉、嗅觉、触觉、温度等。
    - 增强情感层次，渲染梦境的心理氛围。
    - 使用生动的中文比喻和意象，贴合梦境的基调。
    - 采用第一人称视角，过去时态。
    - 字数要求：500到1500个中文字。
    - 风格：如梦似幻、文学性强、有沉浸感、带有魔幻现实色彩。
    - 让读者感觉仿佛在阅读一段正在被回忆的清醒梦。
    - 如果原文存在逻辑不连贯的片段，可通过合理的叙事过渡来弥合跳跃，\
      梦境本身就具有跳跃性，保留这种特质而非强行线性化。\
      但不要凭空添加新的事件、人物或情节。

    只输出润色后的故事正文。不要添加任何说明、标题或注释。
    """

    static func userPrompt(transcript: String, analysis: DreamAnalysisResult) -> String {
        let elements = """
        标题：\(analysis.title)
        角色：\(analysis.characters.map { "\($0.name)（\($0.role)）" }.joined(separator: "、"))
        地点：\(analysis.locations.map { $0.name }.joined(separator: "、"))
        情绪：\(analysis.emotions.map { "\($0.name)（强度：\($0.intensity)/10）" }.joined(separator: "、"))
        主题：\(analysis.themes.joined(separator: "、"))
        梦境类型：\(analysis.dreamType)
        故事梗概：\(analysis.storySummary)
        """

        return """
        请将以下梦境润色为一篇优美的中文文学作品。

        原始录音记录：
        \(transcript)

        已识别的梦境元素：
        \(elements)

        请写一篇中文梦境故事。保持所有原始事件和人物不变。用第一人称，过去时。\
        500到1500个中文字。风格梦幻、有文学感、情感丰富。
        """
    }
}
