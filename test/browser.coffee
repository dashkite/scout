import fs from "node:fs/promises"
import path from "node:path"
import { test } from "@dashkite/amen"
import assert from "@dashkite/assert"

collectJsFiles = ( directory ) ->
  results = []
  entries = await fs.readdir directory, withFileTypes: true
  for entry in entries
    fullPath = path.join directory, entry.name
    if entry.isDirectory()
      nested = await collectJsFiles fullPath
      results.push nested...
    else if entry.name.endsWith ".js"
      results.push fullPath
  results

pathExists = ( candidate ) ->
  try
    await fs.access candidate
    true
  catch
    false

resolveRelativeImport = ( filePath, specifier ) ->
  base = path.resolve ( path.dirname filePath ), specifier
  if await pathExists base
    true
  else if await pathExists "#{ base }.js"
    true
  else
    await pathExists ( path.join base, "index.js" )

assertCleanBrowserFile = ( filePath ) ->
  content = await fs.readFile filePath, "utf8"
  assert !( /(?:from|import)\s*["']node:/.test content ),
    "Found node: import in #{ filePath }"
  assert !( /\brequire\s*\(/.test content ),
    "Found require() in #{ filePath }"
  assert !( /\bmodule\.exports\b/.test content ),
    "Found module.exports in #{ filePath }"
  assert !( /\bBuffer\b/.test content ),
    "Found Buffer reference in #{ filePath }"
  importPattern = /(?:from|import)\s*["'](\.[^"']+)["']/g
  for match from content.matchAll importPattern
    specifier = match[ 1 ]
    exists = await resolveRelativeImport filePath, specifier
    assert exists, "Dangling relative import '#{ specifier }' in #{ filePath }"
  return

export default ->
  test "browser bundle purity", ->
    rootDir = path.resolve "./build/browser/src"
    files = await collectJsFiles rootDir
    assert ( files.length >= 21 ),
      "Expected at least 21 compiled browser source files"
    for filePath in files
      await assertCleanBrowserFile filePath

    discoverJs = await fs.readFile ( path.join rootDir, "discover.js" ), "utf8"
    indexJs = await fs.readFile ( path.join rootDir, "index.js" ), "utf8"
    assert ( discoverJs.includes "discover" ),
      "Missing discover in build/browser/src/discover.js"
    assert ( indexJs.includes "discover" ),
      "Missing discover in build/browser/src/index.js"
    for removed in [ "seed", "clear" ]
      assert !( discoverJs.includes removed ),
        "Unexpected #{ removed } in build/browser/src/discover.js"
      assert !( indexJs.includes removed ),
        "Unexpected #{ removed } in build/browser/src/index.js"
    return
