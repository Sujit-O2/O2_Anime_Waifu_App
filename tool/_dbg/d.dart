void main() {
  final source = '/* a /* b */ c */ tail';
  var i = 0;
  var depth = 1;
  while (i < source.length && depth > 0) {
    print('i=$i ch="${source[i]}" depth=$depth');
    if (source.startsWith('/*', i)) { depth++; i += 2; print('  open'); }
    else if (source.startsWith('*/', i)) { depth--; i += 2; print('  close'); }
    else { i++; }
  }
  print('end i=$i depth=$depth rest="${source.substring(i)}"');
}
