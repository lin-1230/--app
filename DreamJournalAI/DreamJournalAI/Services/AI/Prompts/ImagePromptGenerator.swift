import Foundation

/// AI prompt templates for generating image creation prompts (Chinese input, English output)
enum ImagePromptGenerator {
    static let systemPrompt = """
    You are an expert AI art prompt engineer. You create highly detailed, \
    visually evocative prompts for AI image generation models. \
    You understand the strengths and syntax of different platforms \
    (DALL-E, Midjourney, Stable Diffusion, Flux) and tailor prompts accordingly.

    Key principles:
    - DALL-E: Natural language paragraph, rich descriptive detail
    - Midjourney: Keyword-rich, comma-separated, with tech parameters
    - Stable Diffusion: Weighted tokens with (emphasis:1.2) notation
    - Flux: Cinematic narrative style with camera/lens references

    Include: scene composition, lighting, mood, color palette, style references, \
    camera angle, atmosphere, level of detail.

    Also generate a universal negative prompt.

    The input will be in Chinese. Generate the output prompts in English.
    Return ONLY valid JSON. No markdown, no explanation.
    """

    static func userPrompt(
        title: String,
        storySummary: String,
        sceneDescriptions: [String],
        emotions: [String],
        locations: [String],
        characters: [String],
        dreamType: String,
        style: ImageStyle
    ) -> String {
        return """
        Create detailed English image generation prompts for a Chinese dream.

        Dream Title: \(title)
        Story: \(storySummary)
        Key Scenes: \(sceneDescriptions.joined(separator: " | "))
        Emotions: \(emotions.joined(separator: ", "))
        Locations: \(locations.joined(separator: ", "))
        Characters: \(characters.joined(separator: ", "))
        Dream Type: \(dreamType)
        Art Style: \(style.rawValue)

        Return ONLY valid JSON:
        {
          "dalle_prompt": "Natural language paragraph for DALL-E. Include \(style.dallePromptModifier).",
          "midjourney_prompt": "Comma-separated keywords for Midjourney. Include --ar 16:9 --style raw --v 6.0.",
          "stable_diffusion_prompt": "Weighted tokens for Stable Diffusion. Use (emphasis:1.2) notation.",
          "flux_prompt": "Cinematic narrative prompt for Flux. Include camera angle, lens type, film stock.",
          "universal_negative_prompt": "Universal negative prompt covering blur, distortion, extra limbs, etc."
        }
        """
    }
}
