// Translates stdin between English and Simplified Chinese, on this Mac.
// Prints the source language on the first line, then the translation.
// Compiled and cached by bin/tmux-translate.
import Foundation
import Translation

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

let input = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)

// Mostly Chinese when there are at least as many Han characters as Latin words.
let han = input.matches(of: #/\p{Han}/#).count
let latin = input.matches(of: #/[A-Za-z]+/#).count
let isChinese = han > 0 && han >= latin

let english = Locale.Language(identifier: "en")
let chinese = Locale.Language(identifier: "zh-Hans")
let source = isChinese ? chinese : english
let target = isChinese ? english : chinese

guard await LanguageAvailability().status(from: source, to: target) == .installed else {
  fail("Download English and Chinese (Simplified) in System Settings > General > "
    + "Language & Region > Translation Languages.")
}

do {
  let session = TranslationSession(installedSource: source, target: target)
  let result = try await session.translate(input)
  print(isChinese ? "zh" : "en")
  print(result.targetText)
} catch {
  fail("Translation failed: \(error.localizedDescription)")
}
