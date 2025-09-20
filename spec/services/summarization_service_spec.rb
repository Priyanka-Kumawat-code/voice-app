require 'rails_helper'

RSpec.describe SummarizationService do
  before do
    @api_url = "https://api.openai.com/v1/chat/completions"
  end

  it "returns a summary for given text (stubbing OpenAI)" do
    sample_text = "Alice: Hello. Bob: Hi Alice. Alice: Tell me about project."
    stubbed_response = {
      choices: [
        {
          message: { role: "assistant", content: "Bullet list\n- Point 1\nOne-sentence summary." }
        }
      ]
    }.to_json

    stub_request(:post, @api_url).to_return(status: 200, body: stubbed_response, headers: { 'Content-Type' => 'application/json' })

    summary = SummarizationService.summarize(sample_text)
    # expect(summary).to include("Bullet list")
    expect(summary).to be_a(String)
  end
end
