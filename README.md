# LankaStudent

Practice Sri Lankan GCE O/L questions and read past papers on a phone or computer. This Flutter project is in early development.

## Try a paper

Open **Downloads & MCQ papers**, choose **2025 Science**, then select **Download** while online. Reopen the paper in the same browser profile to study offline. Keep the local server running. Clearing browser storage can remove saved papers and progress.

## Run version 0.3

Extract [the full source archive](LankaStudent-source-v0.3.zip) into a new folder for the complete Android project, web reader and bundled PDF.js dependencies. The archive contains source only. Use Flutter 3.50.4 and run these commands from the extracted folder.

```sh
flutter pub get
flutter test
flutter build web --no-web-resources-cdn --no-tree-shake-icons
dart tool/serve.dart
```

Open http://127.0.0.1:51482/ in Chrome or Edge. The local server handles PDF requests. Profiles and progress stay on the device.

## Contributing

For a quiz or reader bug, include the subject, paper, device and steps to reproduce. Remove personal details from screenshots. Third-party licenses are included under web/pdfjs in the archive.
