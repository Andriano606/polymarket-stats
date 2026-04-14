# frozen_string_literal: true

require "pagy"
require "pagy/toolbox/paginators/method"   # provides Pagy::Method for controllers

Pagy::OPTIONS[:limit]     = 25   # Default items per page
Pagy::OPTIONS[:max_limit] = 100  # Maximum items per page a client can request
Pagy::OPTIONS.freeze
