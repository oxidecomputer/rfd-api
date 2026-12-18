# Adds a header to the top of an RFD listing its authors, labels, last update
# and state, like the one on the RFD site. The block is added to the parsed
# document, so the source is unchanged. In PDFs it is drawn between the title
# and the table of contents.
#
# rfd-processor embeds this file and rfd-ts/src/state-descriptions.json, writes
# both to a temp directory at render time, and loads this file with
# `asciidoctor-pdf -r`. It passes the authors and update time as the
# `rfd-authors` and `rfd-updated` attributes, which the document cannot
# override.
require 'asciidoctor/extensions'
require 'json'

module RfdHeader
  STATE_DESCRIPTIONS =
    JSON.parse(File.read(File.join(__dir__, 'state-descriptions.json'))).freeze

  def self.rows(doc)
    labels = doc.attr('labels', '').split(',')
    state = doc.attr('state', '').strip

    rows = []
    rows << ['Authors', authors(doc)]
    rows << ['Labels', list(labels)]
    rows << ['Updated', doc.attr('rfd-updated', '').strip]
    rows << ['State', state(state)]
    rows.reject { |_, value| value.empty? }
  end

  # Author names without emails, split the way rfd-site's generateAuthors
  # does. `rfd-authors` is rfd-data's authors value (what the API serves), so it
  # matches the site; Asciidoctor's own `authors` parsing mangles emails.
  def self.authors(doc)
    raw = doc.attr('rfd-authors', '')
    separator = raw.include?(';') ? ';' : ','
    names = raw.split(separator).map { |author| author.sub(/<(.+)>/, '').strip }
    escape list(names)
  end

  def self.escape(text)
    text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
  end

  def self.list(values)
    values.map(&:strip).reject(&:empty?).join(', ')
  end

  def self.state(state)
    return '' if state.empty?

    description = STATE_DESCRIPTIONS[state.downcase]
    name = state.capitalize
    description.nil? || description.empty? ? name : "#{name}: #{description}"
  end
end

Asciidoctor::Extensions.register do
  tree_processor do
    process do |doc|
      rows = RfdHeader.rows(doc)
      next if rows.empty?

      header = create_list doc, :dlist, 'role' => 'rfd-header'
      header.style = 'horizontal'
      rows.each do |label, value|
        term = create_list_item header, label
        desc = create_list_item header, value
        # Header attribute values are already escaped; show them as plain text.
        [term, desc].each { |item| item.subs.clear }
        header.items << [[term], desc]
      end
      doc.blocks.unshift header
      nil
    end
  end
end

# asciidoctor-pdf reserves the space for a table of contents at the top of the
# document (allocate_toc) before it converts any blocks. Draw the header first
# so it sits above the table of contents instead of below it.
if (base = Asciidoctor::Converter.for 'pdf')
  class RfdHeaderPdfConverter < base
    register_for 'pdf'

    def allocate_toc doc, toc_num_levels, toc_start_cursor, *rest
      if !@rfd_header_drawn && (header = doc.blocks.find { |block| block.role? 'rfd-header' })
        convert header
        doc.blocks.delete header
        # Start the table of contents below the header.
        toc_start_cursor = cursor
      end
      super doc, toc_num_levels, toc_start_cursor, *rest
    end

    def convert_dlist node
      @rfd_header_drawn = true if node.role? 'rfd-header'
      super
    end
  end
end
