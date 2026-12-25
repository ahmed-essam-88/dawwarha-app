# Recycling centres data (assets/data/centers.json)

## Where the rows come from

Every row is one real place as it is listed on Google Maps. The name, category, address, phone,
opening hours and coordinate in each row were read from that place's own Google Maps page on
25 December 2026, and every row keeps that page as `source_url`, so anyone can open the same listing
and check the pin.

- 130 places in 26 governorates.
- Coverage per governorate: Cairo 13, Dakahlia 12, Alexandria 9, Sharqia 9, Ismailia 8, Qalyubia 8,
  Beni Suef 7, Fayoum 7, Damietta 6, Gharbia 6, Menoufia 6, Kafr El-Sheikh 5, Qena 5, Suez 5,
  Luxor 4, Sohag 4, Asyut 3, Giza 3, Beheira 2, Port Said 2, and one each in Aswan, Matruh, Minya,
  New Valley, Red Sea and South Sinai.
- North Sinai: nothing verifiable was found, so it has no rows. An empty governorate is a real answer,
  not a gap to fill with a guess.

OpenStreetMap was checked first and holds only 8 recycling points in the whole country, most of them
unnamed, so it cannot carry a nationwide list.

## What a row means

`category` is Google's own category for the place. It is not a promise that the place accepts
household waste from the public: many are factories, scrap yards or B2B buyers. The app shows the
category and the phone number so a person can call before travelling.

`materials` is filled only when the place's own name or category states a material (plastic, paper,
metal, glass, e-waste, textile). Everything else is `mixed`, which means "unknown", not "takes all".

## Caveat worth knowing

Google's Maps Platform terms restrict copying and re-using Places content outside Google. Shipping a
list of places built from Google Maps listings sits in that grey area. The rows are attributed and
link back to the listing, which is the honest version, but if this app is ever published widely the
right fix is to re-source the rows from the places' own websites, governorate open-data pages, or
OpenStreetMap once coverage there improves.
