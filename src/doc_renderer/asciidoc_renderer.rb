# frozen_string_literal: true

require 'asciidoctor'
require 'asciidoctor-kroki'
require_relative '../config'

module DocRenderer
  # Render AsciiDoc documentation
  module AsciidocRenderer
    ATTRIBUTES = {
      'license' => 'All rights reserved. Use is subject to license terms.',
      'docinfo' => 'shared',
      '!webfonts' => nil,
      'linkcss' => true,
      'copycss' => true,
      'icons' => 'font',
      '!iconfont-remote' => nil,
      'toclevels' => 3,
      'kroki-server-url' => Config::KROKI_URL,
      'kroki-default-options' => 'inline',
      'kroki-default-format' => 'svg',
      'kroki-fetch-diagram' => true
    }.freeze

    # Always render: a document can include others, its own timestamp does not tell if it has changed.
    # The HTML file is written next to the document, where Asciidoctor also puts stylesheet and diagrams.
    # @param [String] file Absolute path
    # @return [String] HTML
    def self.render(file)
      html_file = "#{file.delete_suffix File.extname(file)}.html"
      # unsafe: only trusted people write documents
      Asciidoctor.convert_file file, doctype: 'book', backend: 'html5', safe: :unsafe,
                                     to_file: html_file, attributes: ATTRIBUTES
      File.read html_file, encoding: 'utf-8'
    end
  end
end
