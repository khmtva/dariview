import 'dart:io';
import 'package:image/image.dart' as img;

void main() async {
  print('Loading logo.jpeg...');
  final File file = File('assets/icon/logo.jpeg');
  final img.Image? original = img.decodeImage(file.readAsBytesSync());
  
  if (original == null) {
    print('Failed to decode image');
    return;
  }
  
  print('Original size: ${original.width} x ${original.height}');
  
  // Calculate new size (1.6x padding to fit nicely inside the circle)
  final int newSize = (original.width * 1.6).toInt();
  
  // Sample the background color from the corner of the original image
  // Usually the corner pixel will give us the background color
  final pixel = original.getPixel(0, 0);
  
  // Create a new image with the background color
  final img.Image padded = img.Image(width: newSize, height: newSize);
  
  // Fill the new image with the background color
  for (var y = 0; y < newSize; y++) {
    for (var x = 0; x < newSize; x++) {
      padded.setPixel(x, y, pixel);
    }
  }
  
  // Draw the original image in the center
  final dstX = (newSize - original.width) ~/ 2;
  final dstY = (newSize - original.height) ~/ 2;
  
  img.compositeImage(padded, original, dstX: dstX, dstY: dstY);
  
  // Save the new image
  final outFile = File('assets/icon/logo_splash.png');
  outFile.writeAsBytesSync(img.encodePng(padded));
  
  print('Saved padded image to assets/icon/logo_splash.png');
}
