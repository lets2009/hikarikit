# frozen_string_literal: true

Gem::Specification.new do |s|
  s.name = 'hikarikit'
  s.version = '1.0.0'
  s.summary = '日本の業務でよく使う定番の処理（日付・文字・番号ほか）を、標準ライブラリだけでまとめた部品集'
  s.description = '和暦・祝日・営業日・年齢、全角半角・全銀カナ・CP932 検査、検査用数字・電話番号・郵便番号・公的コードなど。' \
                  '外部ライブラリに依存しない。'
  s.authors = ['Mileage Techno']
  s.homepage = 'https://mileage-techno.com/'
  s.license = 'Nonstandard'
  s.required_ruby_version = '>= 3.0'
  s.files = Dir['lib/**/*.rb'] + ['README.md']
  s.require_paths = ['lib']
end
