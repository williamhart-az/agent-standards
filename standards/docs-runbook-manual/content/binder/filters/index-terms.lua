-- index-terms.lua
-- Pandoc Lua filter that converts ((Term)) and ((Category:Subterm))
-- into LaTeX \index{} commands for back-of-book index generation.
--
-- Usage in _quarto.yml:
--   filters:
--     - filters/index-terms.lua
--
-- Syntax in .qmd files:
--   ((Term))              -> \index{Term}           visible: "Term"
--   ((Category:Subterm))  -> \index{Category!Subterm} visible: "Subterm"

function Str(el)
  -- Match ((Category:Subterm)) with optional surrounding punctuation
  local pre, cat, sub, post = el.text:match(
    "^(.-)%(%((.+):(.+)%)%)(.*)$"
  )
  if cat and sub then
    local out = {}
    if pre ~= "" then table.insert(out, pandoc.Str(pre)) end
    table.insert(out, pandoc.RawInline(
      "latex", "\\index{" .. cat .. "!" .. sub .. "}"
    ))
    table.insert(out, pandoc.Str(sub))
    if post ~= "" then table.insert(out, pandoc.Str(post)) end
    return out
  end

  -- Match ((Term)) with optional surrounding punctuation
  local pre2, term, post2 = el.text:match(
    "^(.-)%(%((.+)%)%)(.*)$"
  )
  if term then
    local out = {}
    if pre2 ~= "" then table.insert(out, pandoc.Str(pre2)) end
    table.insert(out, pandoc.RawInline(
      "latex", "\\index{" .. term .. "}"
    ))
    table.insert(out, pandoc.Str(term))
    if post2 ~= "" then table.insert(out, pandoc.Str(post2)) end
    return out
  end

  -- No match — return unchanged
  return nil
end

-- Also handle cases where (( and )) are split across
-- multiple Str elements by Pandoc's tokenizer.
-- Process at the Inlines level for robustness.
function Inlines(inlines)
  local result = pandoc.List()
  local i = 1
  while i <= #inlines do
    local el = inlines[i]
    if el.t == "Str" then
      -- Check if this Str starts with (( and we need to
      -- collect tokens until ))
      local full = el.text
      if full:match("^%(%(") and not full:match("%)%)$") then
        -- Collect subsequent elements until we find ))
        local collected = { full }
        local j = i + 1
        while j <= #inlines do
          local next_el = inlines[j]
          if next_el.t == "Str" then
            table.insert(collected, next_el.text)
            if next_el.text:match("%)%)$") then
              j = j + 1
              break
            end
          elseif next_el.t == "Space" then
            table.insert(collected, " ")
          else
            break
          end
          j = j + 1
        end
        local combined = table.concat(collected)
        -- Try to match the combined string
        local cat, sub = combined:match(
          "^%(%((.+):(.+)%)%)$"
        )
        if cat and sub then
          result:insert(pandoc.RawInline(
            "latex",
            "\\index{" .. cat .. "!" .. sub .. "}"
          ))
          result:insert(pandoc.Str(sub))
          i = j
        else
          local term = combined:match("^%(%((.+)%)%)$")
          if term then
            result:insert(pandoc.RawInline(
              "latex", "\\index{" .. term .. "}"
            ))
            result:insert(pandoc.Str(term))
            i = j
          else
            result:insert(el)
            i = i + 1
          end
        end
      else
        result:insert(el)
        i = i + 1
      end
    else
      result:insert(el)
      i = i + 1
    end
  end
  return result
end
