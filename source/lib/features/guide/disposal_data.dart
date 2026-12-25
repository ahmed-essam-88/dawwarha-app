/// «أرمي دي فين؟» — where an item goes, for the things the scanner cannot do.
///
/// This is general household guidance, not a local collection rule: what a
/// governorate or a building accepts differs. Where the app has no verified
/// place to send the user, the note says so instead of naming a place.
class DisposalItem {
  final String ar, en;
  final String bin; // plastic, paper, glass, metal, organic, ewaste, oil, batteries, medicine, textile, other
  final String noteAr, noteEn;
  const DisposalItem(this.ar, this.en, this.bin, this.noteAr, this.noteEn);
}

const disposalBins = ['plastic', 'paper', 'glass', 'metal', 'organic', 'ewaste', 'oil', 'batteries', 'medicine', 'textile', 'other'];

const disposalItems = <DisposalItem>[
  DisposalItem('زجاجة مياه بلاستيك', 'Plastic water bottle', 'plastic',
      'فضّيها، ولو القواعد عندكم بتسمح سيب الغطا. اضغطها عشان تشيل مكان أقل.', 'Empty it and leave the cap on if your local rules allow. Squash it to take less room.'),
  DisposalItem('علبة زبادي بلاستيك', 'Yoghurt tub', 'plastic',
      'اشطفها الأول. العلبة اللي فيها بقايا أكل بتلوّث البالة.', 'Rinse it first. A tub with food left in it spoils the bale.'),
  DisposalItem('كيس بلاستيك', 'Plastic bag', 'plastic',
      'الأكياس الرقيقة مش كل المشترين بياخدوها. اسأل المشتري قبل ما تجمعها.', 'Thin bags are not taken by every buyer. Ask before you collect them.'),
  DisposalItem('بلاستيك صلب', 'Hard plastic', 'plastic',
      'من أعلى أنواع البلاستيك سعرًا. اغسله وافصله عن الأكياس.', 'One of the better priced plastics. Wash it and keep it away from bags.'),
  DisposalItem('كرتونة', 'Cardboard box', 'paper',
      'اسطّحها وخليها ناشفة. الكرتون المبلول بيخسر قيمته.', 'Flatten it and keep it dry. Wet cardboard loses its value.'),
  DisposalItem('جرنال أو ورق', 'Newspaper or paper', 'paper',
      'ناشف ونضيف. الورق المدهون بالأكل أو المبلول مش بيتدوّر.', 'Dry and clean. Paper with food on it or wet paper is not recycled.'),
  DisposalItem('برطمان زجاج', 'Glass jar', 'glass',
      'اشطفه وشيل الغطا. الغطا معدن وبيتحط لوحده.', 'Rinse it and take the lid off. The lid is metal and goes on its own.'),
  DisposalItem('إزاز مكسور', 'Broken glass', 'glass',
      'لفّه في ورق مقوى ومكتوب عليه «زجاج مكسور» قبل ما تحطه. متحطوش سايب في كيس.', 'Wrap it in cardboard and write broken glass on it. Never leave it loose in a bag.'),
  DisposalItem('زجاج أبيض', 'White glass', 'glass',
      'الزجاج الأبيض ليه سعر في القايمة، بس المصدر مش مكتوب فيه إنه بالكيلو، فاتأكد من المشتري.', 'White glass is priced in the list, but the source does not state a per-kg unit, so confirm with the buyer.'),
  DisposalItem('علبة كانز', 'Drink can', 'metal',
      'فضّيها واشطفها، والعلبة المضغوطة بتشيل مكان أقل.', 'Empty and rinse it. A crushed can takes less room.'),
  DisposalItem('علبة صفيح', 'Tin can', 'metal',
      'اشطفها وخلي الغطا جواها عشان ميعور حد.', 'Rinse it and put the lid inside so nobody gets cut.'),
  DisposalItem('ورق فويل ألومنيوم', 'Aluminium foil', 'metal',
      'اشطفه واجمعه كورة. الفويل الرفيع بيتجمع لوحده.', 'Rinse it and ball it up. Thin foil is collected on its own.'),
  DisposalItem('سلك كهرباء', 'Electric wire', 'metal',
      'نحاس، وليه سعر في قايمة الأسعار. اجمعها لوحدها.', 'Copper, and it has a price in the price list. Keep it separate.'),
  DisposalItem('ألومنيوم شباك', 'Window aluminium', 'metal',
      'ألومنيوم وليه سعر. بيتباع للمشتري بالميزان.', 'Aluminium and priced. Sold to a buyer by weight.'),
  DisposalItem('قشر خضار وفاكهة', 'Vegetable and fruit peels', 'organic',
      'مخلفات عضوية. ممكن تتحوّل سماد في البيت لو عندك مكان، ومش بتتحط مع البلاستيك.', 'Organic waste. It can be composted at home if you have the space, and it does not go with plastic.'),
  DisposalItem('بقايا أكل', 'Food leftovers', 'organic',
      'مخلفات عضوية. متحطهاش في كيس البلاستيك اللي هتبيعه.', 'Organic waste. Do not put it in the plastic bag you are going to sell.'),
  DisposalItem('أكياس شاي', 'Tea bags', 'organic',
      'عضوي. لو الكيس نفسه بلاستيك، فضّي الشاي وحط الكيس لوحده.', 'Organic. If the bag itself is plastic, empty the leaves and put the bag aside.'),
  DisposalItem('موبايل قديم', 'Old phone', 'ewaste',
      'مخلفات إلكترونية. متحطهوش في الزبالة العادية، وفيه فروع بتستلمها في قسم نقاط التجميع في الخريطة.', 'E-waste. Do not bin it, and the map has collection points that take it.'),
  DisposalItem('شاحن أو كابل', 'Charger or cable', 'ewaste',
      'مخلفات إلكترونية. اجمعها مع بعض وخدها لنقطة تجميع.', 'E-waste. Keep them together and take them to a collection point.'),
  DisposalItem('بطارية موبايل', 'Phone battery', 'batteries',
      'بطاريات مش زبالة عادية. خدها لنقطة تجميع، ومتحطهاش في كيس معدني.', 'Batteries are not general waste. Take them to a collection point and keep them away from metal.'),
  DisposalItem('بطارية سيارة', 'Car battery', 'batteries',
      'بتتباع لمشتري الخردة، وفيها سعر في قايمة الأسعار. متكسرهاش.', 'Sold to scrap buyers and it is in the price list. Never break it open.'),
  DisposalItem('زيت أكل مستعمل', 'Used cooking oil', 'oil',
      'مش في الحوض ولا في الزبالة. خده لنقطة تجميع، والتطبيق لسه مفيهوش أماكن متأكدة للزيت.', 'Not down the sink and not in the bin. Take it to a collection point; the app does not have verified oil places yet.'),
  DisposalItem('دوا منتهي', 'Expired medicine', 'medicine',
      'متحدفش في الزبالة ولا في الحوض. اسأل صيدلية قريبة لو بتستلمه، والتطبيق لسه مفيهوش أماكن متأكدة للأدوية.', 'Do not bin it or flush it. Ask a nearby pharmacy; the app does not have verified medicine places yet.'),
  DisposalItem('هدوم قديمة', 'Old clothes', 'textile',
      'بتتتبرع أو بتتباع، وفيه أماكن بتستلم منسوجات. متحطهاش في كيس الورق.', 'Donated or sold, and some places take textiles. Do not mix it with paper.'),
  DisposalItem('جزمة قديمة', 'Old shoes', 'textile',
      'بتتتبرع لو لسه صالحة. لو مقطعة، مش كل المشترين بياخدوها.', 'Donated if still usable. If worn out, not every buyer takes them.'),
  DisposalItem('لمبة موفرة', 'Energy-saving bulb', 'other',
      'اللمبات الموفرة فيها زئبق، فمتحطهاش في الزبالة العادية. خدها لنقطة تجميع.', 'Energy-saving bulbs contain mercury, so not general waste. Take them to a collection point.'),
  DisposalItem('علبة تترا', 'Tetra pack', 'other',
      'علب العصير واللبن مخلوطة ورق وألومنيوم وبلاستيك، ومش كل المشترين بياخدوها. اشطفها واسأل.', 'Juice and milk cartons mix paper, aluminium and plastic, and not every buyer takes them. Rinse and ask.'),
  DisposalItem('إطار عجلة', 'Tyre', 'other',
      'إطارات ليها سعر في قايمة الأسعار، ومش كل مكان بياخدها. اسأل قبل ما تروح.', 'Tyres have a price in the list and not every place takes them. Ask before you go.'),
];
