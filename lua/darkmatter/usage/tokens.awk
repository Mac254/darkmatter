BEGIN {
  split("ts tsx js jsx mjs cjs vue svelte astro", names, " ")
  for (i in names) web[names[i]] = 1
}
{
  cut = index($0, ":")
  path = substr($0, 1, cut - 1)
  line = substr($0, cut + 1)
  sub(/^[ \t]+/, "", line)
  sub(/[ \t\r]+$/, "", line)
  size = length(line)
  if (size == 0 || size > 400) next
  parts = split(path, pieces, ".")
  family = pieces[parts] in web ? "web" : pieces[parts]
  if (size > 7 && size < 161) lines[family "\t" line]++
  before = ""
  earlier = ""
  rest = line
  while (match(rest, /[A-Za-z_$][A-Za-z0-9_$]*(-[A-Za-z0-9]+)*/)) {
    token = substr(rest, RSTART, RLENGTH)
    gap = substr(rest, 1, RSTART - 1)
    rest = substr(rest, RSTART + RLENGTH)
    words[token]++
    if (before != "") {
      if (gap ~ /^(\?\.|\.|->|::|!\.)$/) members[token]++
      follows[before "\t" token]++
      if (earlier != "") third[earlier "\t" before "\t" token]++
    }
    earlier = before
    before = token
  }
}
END {
  for (key in words) print "W\t" words[key] "\t" key
  for (key in members) print "M\t" members[key] "\t" key
  for (key in follows) print "F\t" follows[key] "\t" key
  for (key in third) if (third[key] > 1) print "T\t" third[key] "\t" key
  for (key in lines) if (lines[key] > 1) print "L\t" lines[key] "\t" key
}
