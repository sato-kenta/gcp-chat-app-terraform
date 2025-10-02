require 'sinatra'
require 'sinatra/json'
require 'json'
require 'google/cloud/ai_platform/v1'
require 'logger'

# Configure logger
$logger = Logger.new(STDOUT)
$logger.level = Logger::INFO

# Configuration
set :port, ENV['PORT'] || 4567
set :bind, '0.0.0.0'
set :public_folder, File.dirname(__FILE__) + '/public'
set :views, File.dirname(__FILE__) + '/views'

# Google Cloud configuration
PROJECT_ID = ENV['GCP_PROJECT_ID'] || 'your-project-id'
REGION = ENV['GCP_REGION'] || 'asia-northeast1'

# Available models
AVAILABLE_MODELS = [
  { id: 'gemini-pro', name: 'Gemini Pro', description: 'バランスの取れた高性能モデル' },
  { id: 'gemini-1.5-pro', name: 'Gemini 1.5 Pro', description: '最新の高性能モデル' },
  { id: 'gemini-1.5-flash', name: 'Gemini 1.5 Flash', description: '高速レスポンスモデル' }
]

# Initialize Vertex AI client
def get_vertex_ai_client
  require 'google/apis/aiplatform_v1'
  Google::Apis::AiplatformV1::AiplatformService.new
end

# Generate content using Vertex AI Gemini
def generate_ai_response(prompt, model_id)
  begin
    require 'net/http'
    require 'uri'
    require 'json'
    
    # Get access token
    token = `gcloud auth application-default print-access-token`.strip
    
    # Construct API endpoint
    endpoint = "https://#{REGION}-aiplatform.googleapis.com/v1/projects/#{PROJECT_ID}/locations/#{REGION}/publishers/google/models/#{model_id}:generateContent"
    
    uri = URI.parse(endpoint)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    
    request = Net::HTTP::Post.new(uri.request_uri)
    request['Authorization'] = "Bearer #{token}"
    request['Content-Type'] = 'application/json'
    
    payload = {
      contents: [
        {
          role: 'user',
          parts: [{ text: prompt }]
        }
      ],
      generation_config: {
        temperature: 0.7,
        topP: 0.8,
        topK: 40,
        maxOutputTokens: 2048
      }
    }
    
    request.body = payload.to_json
    
    response = http.request(request)
    
    if response.code == '200'
      result = JSON.parse(response.body)
      text = result.dig('candidates', 0, 'content', 'parts', 0, 'text')
      return { success: true, text: text, model: model_id }
    else
      $logger.error("API Error: #{response.code} - #{response.body}")
      return { success: false, error: "API Error: #{response.code}" }
    end
    
  rescue StandardError => e
    $logger.error("Error generating AI response: #{e.message}")
    $logger.error(e.backtrace.join("\n"))
    return { success: false, error: e.message }
  end
end

# Routes
get '/' do
  erb :index, locals: { models: AVAILABLE_MODELS }
end

get '/health' do
  json({ status: 'ok', timestamp: Time.now.to_i })
end

post '/chat' do
  content_type :json
  
  begin
    request_payload = JSON.parse(request.body.read)
    message = request_payload['message']
    model_id = request_payload['model'] || 'gemini-pro'
    
    if message.nil? || message.strip.empty?
      status 400
      return json({ error: 'メッセージが空です' })
    end
    
    $logger.info("Received message: #{message} (model: #{model_id})")
    
    result = generate_ai_response(message, model_id)
    
    if result[:success]
      json({
        response: result[:text],
        model: result[:model],
        timestamp: Time.now.to_i
      })
    else
      status 500
      json({ error: result[:error] })
    end
    
  rescue JSON::ParserError => e
    status 400
    json({ error: 'Invalid JSON' })
  rescue StandardError => e
    $logger.error("Error in /chat endpoint: #{e.message}")
    status 500
    json({ error: 'Internal server error' })
  end
end

get '/models' do
  content_type :json
  json({ models: AVAILABLE_MODELS })
end

# Error handlers
error 404 do
  'Not Found'
end

error 500 do
  'Internal Server Error'
end

# Start server
if __FILE__ == $0
  $logger.info("Starting server on port #{settings.port}")
  $logger.info("Project ID: #{PROJECT_ID}")
  $logger.info("Region: #{REGION}")
  Sinatra::Application.run!
end
