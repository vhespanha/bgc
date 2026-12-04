-- Pandoc filter applied only to this fork's EPUB build, so the output
-- passes epubcheck. Each fix works around something in upstream content
-- that is fine for HTML/PDF but invalid in EPUB.

-- `{.numberLines startFrom="8"}` becomes `data-startFrom`, which is not a
-- valid XHTML custom data attribute (uppercase). EPUB readers do not
-- number lines from it anyway, so drop it.
function CodeBlock(el)
  if el.attributes.startFrom then
    el.attributes.startFrom = nil
    return el
  end
end

-- `[x](someone@example.com)` is a relative link to a missing file.
-- Make bare email targets mailto: links.
function Link(el)
  if el.target:match("^[^/:%s]+@[^/:%s]+%.[^/:%s]+$") then
    el.target = "mailto:" .. el.target
    return el
  end
end
