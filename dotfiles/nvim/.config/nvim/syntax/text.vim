if exists("b:current_syntax")
  finish
endif

syntax match textNumber  "\<\d\+\([.,:]\d\+\)*\>"
syntax match textString  +"[^"]*"+
syntax match textString  "`[^`]*`"
syntax match textUrl     "\<https\?://[^[:space:]<>"]\+"
syntax match textBullet  "^\s*\zs\([-*+•]\|\d\+[.)]\)\ze\s"
syntax match textHeading "^\u[[:upper:][:digit:] ]\{2,}:\?$"
syntax match textComment "\(^\|\s\)\zs#.*" contains=textUrl

highlight default link textNumber  Number
highlight default link textString  String
highlight default link textUrl     Underlined
highlight default link textBullet  Special
highlight default link textHeading Title
highlight default link textComment Comment

let b:current_syntax = "text"
