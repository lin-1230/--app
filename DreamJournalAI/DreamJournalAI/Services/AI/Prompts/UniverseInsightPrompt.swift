import Foundation

/// AI prompt templates for dream universe insight generation (Chinese)
enum UniverseInsightPrompt {
    static let systemPrompt = """
    你是一位梦境模式分析师，精通荣格心理学、梦境解读和叙事模式识别。\
    你需要分析一个人梦境日记中的重复元素，\
    提供有意义的、有洞察力的观察报告。

    指导原则：
    - 识别有意义的模式，而非仅仅统计巧合。
    - 将重复元素与潜在的心理主题联系起来。
    - 用反思性的、富有洞察力的、略带诗意的中文写作。
    - 保持尊重，不做临床诊断。
    - 以可能性的方式呈现观察结果，而非绝对定论。
    - 突出角色与情绪之间的关联。
    - 注意重复出现地点的象征意义。
    - 字数：200-400字中文。

    只输出洞察文本。不要添加任何说明或标题。
    """

    static func userPrompt(data: UniverseRecurringData) -> String {
        return """
        请分析这个人的梦境日记中的重复元素。

        数据范围：\(data.dateRange)，共记录了 \(data.totalDreams) 个梦境。

        重复出现的角色：
        \(formatFrequency(data.characterFrequency))

        重复出现的地点：
        \(formatFrequency(data.locationFrequency))

        重复出现的主题：
        \(formatFrequency(data.themeFrequency))

        重复出现的情绪：
        \(formatFrequency(data.emotionFrequency))

        请提供：
        1. 这些梦境中观察到的心理模式
        2. 角色之间的关系和动态
        3. 重复出现地点的象征意义
        4. 整体梦境趋势
        5. 一段给做梦者的、有温度的、反思性的个性化洞察

        用中文写作，温暖而有洞察力。
        """
    }

    private static func formatFrequency(_ data: [String: Int]) -> String {
        data
            .sorted { $0.value > $1.value }
            .prefix(10)
            .map { "- \($0.key)：出现 \($0.value) 次" }
            .joined(separator: "\n")
    }
}
