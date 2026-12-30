# frozen_string_literal: true

require_relative 'base_controller'

module SecureAccess
  module Controller
    # Deliver documents and the files they need
    class DocumentController < BaseController
      ASCIIDOC = %w[.adoc .asciidoc].freeze
      ASSETS = {
        '.css' => 'text/css',
        '.js' => 'text/javascript',
        '.svg' => 'image/svg+xml'
      }.freeze
      # Browsers may keep assets, but shared caches must not
      ASSET_HEADERS = { 'cache-control' => 'private, max-age=3600' }.freeze

      private

      def get
        file = find_file
        return @response.not_found unless file

        case type = File.extname(file)
        when *ASCIIDOC then @response.success render_asciidoc(file)
        when '.html' then @response.success read(file)
        when *ASSETS.keys then @response.success read(file), type: ASSETS[type], headers: ASSET_HEADERS
        else @response.not_found 'Unknown file type'
        end
      end

      # The user has access to the requested path, but a symbolic link could lead to another place
      # @return [String, nil] Absolute path
      def find_file
        file = "#{File.realpath Config::BASE_DIR}#{@request.path}"
        file if File.file?(file) && File.realpath(file) == file
      end

      def render_asciidoc(file)
        # Other files do not need the slow Asciidoctor
        require_relative '../../doc_renderer/asciidoc_renderer'
        DocRenderer::AsciidocRenderer.render file
      end

      def read(file)
        File.read file, encoding: 'utf-8'
      end
    end
  end
end
