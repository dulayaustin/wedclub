# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Client IP behind the proxies", type: :request do
  let(:visitor_ip) { "203.0.113.7" }
  let(:kamal_proxy_ip) { "172.18.0.2" }

  def client_ip_for(*forwarded_ips)
    get rails_health_check_path,
        headers: { "X-Forwarded-For" => forwarded_ips.join(", ") },
        env: { "REMOTE_ADDR" => "127.0.0.1" }
    request.remote_ip
  end

  it "is the visitor's own address when the request comes through Cloudflare" do
    expect(client_ip_for(visitor_ip, "172.70.1.1", kamal_proxy_ip)).to eq(visitor_ip)
    expect(client_ip_for("2001:db8::7", "2606:4700::1", kamal_proxy_ip)).to eq("2001:db8::7")
  end

  it "is the visitor's own address when the request reaches the server directly" do
    expect(client_ip_for(visitor_ip, kamal_proxy_ip)).to eq(visitor_ip)
  end

  it "ignores an address the visitor made up" do
    expect(client_ip_for("198.51.100.9", visitor_ip, "172.70.1.1", kamal_proxy_ip)).to eq(visitor_ip)
    expect(client_ip_for("198.51.100.9", visitor_ip, kamal_proxy_ip)).to eq(visitor_ip)
  end
end
