# Invoice Reader

A Flutter app that reads an invoice with AI and checks its numbers. Choose a
photo or PDF, and [Claude](https://www.anthropic.com/claude) returns the seller,
buyer, lines and totals as structured data.

**[Try it in your browser](https://ahmedgoda2.github.io/invoice_reader/)**. The
sample works without an API key.

![The sample invoice beside the details read from it](docs/sample.png)

## How it works

1. The app sends the file to the Claude API with a JSON schema for the answer.
2. Claude copies what is printed. It is told not to correct or calculate.
3. Plain Dart code checks the arithmetic: each line, the subtotal and the total.

Keeping step 3 out of the AI means a misread digit, or a mistake on the paper,
is shown to you. In the sample, one line is wrong on purpose.

You can copy the lines into a spreadsheet. Always compare the details with the
original invoice.

## Your API key

To read your own invoice you need a key from the
[Claude Console](https://platform.claude.com). Each invoice uses your API
credit. The app keeps the key in memory only and sends it straight to the Claude
API. The invoice goes there too, so don't use documents you aren't allowed to
share.

An app for a team should keep one key on a server instead.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install).

```
flutter pub get
flutter run -d chrome
flutter test
```

## The code

- `lib/invoice.dart`: the data, the arithmetic checks and the spreadsheet export
- `lib/invoice_api.dart`: the request to Claude and its errors
- `lib/main.dart`: the screen
