require 'sinatra'
require 'net/http'
require 'uri'
require 'nokogiri'
require 'json'

CMC_SLUG_MAP = {
  'BTC' => 'bitcoin',
  'ETH' => 'ethereum',
  'DOT' => 'polkadot-new',
  'BNB' => 'bnb',
  'DAI' => 'multi-collateral-dai',
  'BUSD' => 'binance-usd',
  'USDT' => 'tether',
  'SOL' => 'solana',
  'TON' => 'toncoin',
  'AVAX' => 'avalanche',
  'ADA' => 'cardano',
  'TRX' => 'tron',
  'ARB' => 'arbitrum',
  'LINA' => 'linear',
  'MATIC' => 'polygon',
  'POL' => 'polygon-ecosystem-token'
}.freeze

COINGECKO_SLUG_MAP = {
  'DOT' => 'polkadot',
  'DAI' => 'dai',
  'BUSD' => 'binance-usd'
}.freeze

get '/price/:asset' do
  asset = params[:asset].upcase
  price = crypto_price(asset)
  
  if price
    content_type :text
    price.to_s
  else
    status 404
    content_type :text
    "Price not found for asset: #{asset}"
  end
end

private

def crypto_price(asset)
  price_from_coinmarketcap(asset) || price_from_coingecko(asset)
end

def price_from_coinmarketcap(asset)
  slug = CMC_SLUG_MAP[asset]
  return nil unless slug

  url = "https://coinmarketcap.com/currencies/#{slug}/"
  
  begin
    uri = URI(url)
    response = Net::HTTP.get_response(uri)
    
    if response.code == '200'
      html = Nokogiri::HTML(response.body)
      # Look for the price pattern in the HTML
      price_text = html.text.match(/is \$([\d.,]+) USD with a 24-hour trading volume/)
      
      if price_text
        price = price_text[1].gsub(',', '').to_f
        return price if price > 0
      end
    end
  rescue => e
    puts "Error fetching from CoinMarketCap: #{e.message}"
  end
  
  nil
end

def price_from_coingecko(asset)
  slug = COINGECKO_SLUG_MAP[asset] || CMC_SLUG_MAP[asset]
  return nil unless slug

  url = "https://www.coingecko.com/en/coins/#{slug}/"
  
  begin
    uri = URI(url)
    response = Net::HTTP.get_response(uri)
    
    if response.code == '200'
      html = Nokogiri::HTML(response.body)
      # Look for price in data-target="price.price" span
      price_element = html.at_css('span[data-target="price.price"]')
      
      if price_element
        price_text = price_element.text.match(/\$([\d.,]+)/)
        if price_text
          price = price_text[1].gsub(',', '').to_f
          return price if price > 0
        end
      end
      
      # Fallback: try to find price in text
      price_text = html.text.match(/is \$([\d.,]+) USD/)
      if price_text
        price = price_text[1].gsub(',', '').to_f
        return price if price > 0
      end
    end
  rescue => e
    puts "Error fetching from CoinGecko: #{e.message}"
  end
  
  nil
end

