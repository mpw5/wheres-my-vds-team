# frozen_string_literal: true

require 'graphql/client'
require 'graphql/client/http'

module Vds
  module GraphQlClient
    ENDPOINT = 'https://api-pdcvds.mwmbwls.co.uk/graphql'

    HTTP = GraphQL::Client::HTTP.new(ENDPOINT) do
      def headers(_context)
        {
          'Content-Type' => 'application/json',
          'Accept' => 'application/graphql-response+json'
        }
      end
    end

    # The API disables introspection, so load the schema from a local definition.
    Schema = GraphQL::Schema.from_definition(File.join(__dir__, 'schema.graphql'))
    Client = GraphQL::Client.new(schema: Schema, execute: HTTP)
  end
end
