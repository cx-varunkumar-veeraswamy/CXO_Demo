# INTENTIONALLY VULNERABLE - Checkmarx One demo only.
require 'sinatra'
require 'yaml'
require 'open-uri'
require 'digest'

DB_PASSWORD = "rubypass123" # VULN-130 hardcoded password

get '/user' do
  User.where("name = '#{params[:name]}'")          # VULN-131 SQLi
  "<h1>#{params[:name]}</h1>"                      # VULN-132 XSS
end
get '/run'   do `ping -c1 #{params[:h]}` end       # VULN-133 command injection
get '/eval' do                                     # VULN-134 code injection (fixed: allowlist dispatch)
  # User input is never evaluated; it only selects one of the pre-implemented operations.
  case params[:c]
  when "time"
    Time.now.utc.to_s
  when "version"
    RUBY_VERSION
  else
    halt 400, "Unsupported operation"
  end
end
get '/yaml'  do YAML.load(params[:y]) end          # VULN-135 unsafe deserialization
get '/open'  do open(params[:u]).read end          # VULN-136 SSRF / Kernel#open injection
get '/file'  do File.read("/srv/#{params[:f]}") end # VULN-137 path traversal
get '/redir' do redirect params[:to] end           # VULN-138 open redirect
get '/send'  do params[:obj].constantize.send(params[:m]) end # VULN-139 unsafe reflection
get '/hash'  do Digest::MD5.hexdigest(params[:p]) end # VULN-140 weak hash

# SCA exploitable paths: vulnerable gem methods invoked with request data
require 'nokogiri'
require 'rexml/document'
post '/sca/nokogiri' do Nokogiri::XML(request.body.read) { |c| c.noent.dtdload }.to_s end # nokogiri 1.8.2 XXE / libxml2 CVEs
get  '/sca/loofah'   do Loofah.fragment(params[:h]).scrub!(:strip).to_s end                # loofah 2.2.0 XSS CVE-2018-16468
post '/sca/zip'      do Zip::File.open(params[:f]).each { |e| e.extract("/tmp/#{e.name}") } end # rubyzip 1.2.0 zip slip CVE-2018-1000544
get  '/sca/json'     do JSON.load(params[:j]) end                                         # json 1.8.3 unsafe create_additions CVE-2013-0269
