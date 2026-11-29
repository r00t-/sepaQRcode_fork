# sepaQRcode
*No more typing of IBAN, BIC, Beneficiary and References!*

This library lets you create QRcodes that contain the information you need for SEPA credit transfers according to the standard EPC069-12, V2.0 2 July 2015 of the European Payments Council. This codes can be read by many online-banking apps.

## Known limitations

The Charset value is currently ignored and as default set to UTF-8. You should be safe if you input your text (receiver, references) as UTF-8 as well. Essentially the qr-encoded data itself does not contain any charset information and it is up to the decoding party (smartphone, etc.) to decide what to do - so better always stick to UTF-8.

## Command-line QR code generation

`sepaqr.sh` builds the same newline-separated EPC payload as the JavaScript library and sends it to [`qrencode`](https://github.com/fukuchi/libqrencode) to create a PNG. Install `qrencode`, then run:

```sh
./sepaqr.sh \\
  -n 'Franz Mustermänn' \\
  -b BHBLDEHHXXX \\
  -i DE71110220330123456789 \\
  -a 12.30 \\
  -p GDDS \\
  -r RF18539007547034 \\
  -o transfer.png
```

The beneficiary name (`-n`) and IBAN (`-i`) are required. BIC (`-b`) is required for version `001` (the default); use `-v 002` when creating a version 002 payload that omits BIC. Optional fields include amount (`-a`), purpose (`-p`), creditor reference (`-r`), remittance information (`-m`), and additional information (`-I`). Use either a creditor reference or remittance information, not both. See `./sepaqr.sh -h` for all options. Charset defaults to `1` (UTF-8); specify `-c` to select another EPC charset number.
