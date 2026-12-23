local M = {}

-- Finds a selection in the syntax trees at the cursor, from the innermost injected language to the outermost one.
---@param find fun(root: TSNode, language: string): selection|nil Finds the best selection in one tree.
---@return selection|nil @The first selection that contains the cursor, or the first one if there is none.
---@nodiscard
M.find_selection = function(find)
    local buffer = require("nvim-surround.buffer")
    local ok, parser = pcall(vim.treesitter.get_parser)
    if not ok or not parser then
        return nil
    end

    local curpos = buffer.get_curpos()
    local row, col = curpos[1] - 1, curpos[2] - 1
    parser:parse({ row, row + 1 })
    local nearest
    local language_tree = parser:language_for_range({ row, col, row, col })
    while language_tree do
        local tree = language_tree:tree_for_range({ row, col, row, col })
        local selection = tree and find(tree:root(), language_tree:lang())
        if selection and buffer.is_inside(curpos, { left = selection, right = selection }) then
            return selection
        end
        nearest = nearest or selection
        language_tree = language_tree:parent()
    end
    return nearest
end

-- Gets the selection that a TreeSitter node spans.
---@param node TSNode The given TreeSitter node.
---@return selection @The span of the input node.
---@nodiscard
M.get_node_selection = function(node)
    ---@type integer, integer, integer, integer
    local srow, scol, erow, ecol = node:range()
    srow = srow + 1
    scol = scol + 1
    erow = erow + 1

    if ecol == 0 then
        -- Use the value of the last col of the previous row instead.
        erow = erow - 1
        ecol = math.max(1, vim.fn.col({ erow, "$" }) - 1)
    end
    return {
        first_pos = { srow, scol },
        last_pos = { erow, ecol },
    }
end

-- Finds the nearest selection of a given Tree-sitter node type or types.
---@param node_types string|string[] The Tree-sitter node type(s) to be retrieved.
---@return selection|nil @The selection of the node.
---@nodiscard
M.get_selection = function(node_types)
    local utils = require("nvim-surround.utils")

    if type(node_types) == "string" then
        node_types = { node_types }
    end

    return M.find_selection(function(root)
        -- DFS through the tree and find all nodes that have the given type
        local stack = { root }
        local selections_list = {}
        while #stack > 0 do
            local cur = table.remove(stack)
            if vim.tbl_contains(node_types, cur:type()) then
                local selection = M.get_node_selection(cur)
                selections_list[#selections_list + 1] = { left = selection, right = selection }
            end
            for child in cur:iter_children() do
                stack[#stack + 1] = child
            end
        end
        -- Filter out the best pair of selections from the list
        local best_selections = utils.filter_selections_list(selections_list)
        return best_selections and best_selections.left
    end)
end

return M
