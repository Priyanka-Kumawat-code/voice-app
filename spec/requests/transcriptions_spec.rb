require 'rails_helper'

RSpec.describe "Summaries", type: :request do
  it "returns existing summary" do
    t = Transcription.create!(raw_text: "Short talk", summary: "A short summary", status: "done")
    get "/summary/#{t.id}"
    expect(response).to have_http_status(:ok)
    json = JSON.parse(response.body)
    expect(json["summary"]).to eq("A short summary")
    expect(json["raw_text"]).to eq("Short talk")
  end
end
