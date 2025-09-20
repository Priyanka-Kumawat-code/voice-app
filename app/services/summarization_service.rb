class SummarizationService
  def self.summarize(text)
    return "" if text.blank?
    
    # No need to pass access_token
    client = OpenAI::Client.new

    model = ENV.fetch("OPENAI_SUMMARY_MODEL", "gpt-4o-mini")

    prompt = <<~PROMPT
      Summarize the following conversation in 3-6 bullet points and then 1-sentence summary:
      Conversation:
      #{text}
    PROMPT

    resp = client.chat.completions(
      parameters: {
        model: model,
        messages: [
          { role: "system", content: "You are a concise summarization assistant." },
          { role: "user", content: prompt }
        ],
        temperature: 0.2,
        max_tokens: 300
      }
    )

    # Extract text safely
    resp.dig("choices", 0, "message", "content").to_s
  rescue => e
    Rails.logger.error("SummarizationService error: #{e.message}")
    raise
  end
end
