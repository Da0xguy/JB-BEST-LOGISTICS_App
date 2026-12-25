import 'package:flutter/material.dart';

/// In-store services, with IDs the API accepts and the website's wording.
class StoreService {
  const StoreService({
    required this.id,
    required this.title,
    required this.price,
    required this.duration,
    required this.icon,
    required this.description,
    required this.bring,
    required this.detailLabel,
    required this.detailHint,
  });

  final String id;
  final String title;
  final String price;
  final String duration;
  final IconData icon;
  final String description;
  final String bring;
  final String detailLabel;
  final String detailHint;

  static StoreService byId(String? id) =>
      storeServices.firstWhere((service) => service.id == id,
          orElse: () => storeServices.first);

  static String titleFor(String id) {
    for (final service in storeServices) {
      if (service.id == id) return service.title;
    }
    final words = id.replaceAll('_', ' ');
    return words.isEmpty
        ? 'Appointment'
        : words[0].toUpperCase() + words.substring(1);
  }
}

const storeServices = [
  StoreService(
    id: 'notary_public',
    title: 'Georgia notary public',
    price: r'$10 / signature',
    duration: '15 min',
    icon: Icons.approval_outlined,
    description:
        'Affidavits, deeds, powers of attorney and vehicle titles, notarized by a licensed Georgia notary.',
    bring:
        'Bring a valid government photo ID and leave documents unsigned until you arrive.',
    detailLabel: 'Document type',
    detailHint: 'Affidavit, deed, vehicle title',
  ),
  StoreService(
    id: 'livescan_fingerprinting',
    title: 'Livescan fingerprinting',
    price: 'By quote',
    duration: '20 min',
    icon: Icons.fingerprint_rounded,
    description:
        'Digital fingerprints for employment, licensing, adoption and background checks.',
    bring:
        'Bring a government ID and any agency request form, code or appointment number.',
    detailLabel: 'Agency or purpose',
    detailHint: 'Employment, licensing, adoption',
  ),
  StoreService(
    id: 'passport_photos',
    title: 'Passport photos',
    price: r'$15 / 2 prints',
    duration: '10 min',
    icon: Icons.photo_camera_outlined,
    description:
        'State Department compliant 2×2 photos for passports, visas and permits.',
    bring: 'Bring a photo ID and any application details you already have.',
    detailLabel: 'Photo type',
    detailHint: 'Passport, visa, permit',
  ),
  StoreService(
    id: 'mailbox_rental',
    title: 'Private mailbox setup',
    price: r'$0 for now',
    duration: '15 min',
    icon: Icons.markunread_mailbox_outlined,
    description:
        'Get a real street address with secure mail intake and package alerts.',
    bring:
        'Bring a photo ID, plus business registration papers for a business mailbox.',
    detailLabel: 'Mailbox plan',
    detailHint: 'Personal, business or corporate',
  ),
  StoreService(
    id: 'secure_document_shredding',
    title: 'Secure shredding',
    price: r'$1.49 / lb',
    duration: '15 min',
    icon: Icons.content_cut_rounded,
    description:
        'Locked-console disposal for tax files, statements and legal papers.',
    bring: 'Bring files in bags or boxes, and tell us if you need a receipt.',
    detailLabel: 'What are you shredding?',
    detailHint: 'Two boxes of tax files',
  ),
  StoreService(
    id: 'packing_supplies',
    title: 'Packing supplies',
    price: r'From $2.50',
    duration: '10 min',
    icon: Icons.inventory_2_outlined,
    description:
        'Boxes, tape, bubble wrap and cushioning for moving, mailing and fragile items.',
    bring: 'Tell us what you are packing so we can have the right sizes ready.',
    detailLabel: 'What are you packing?',
    detailHint: 'Books, electronics, glassware',
  ),
  StoreService(
    id: 'shipping_consultation',
    title: 'Shipping advice',
    price: 'Rates vary',
    duration: '20 min',
    icon: Icons.public_rounded,
    description:
        'Domestic and international options, packing recommendations and pickups.',
    bring:
        'Bring package dimensions, the destination and any special handling notes.',
    detailLabel: 'Shipment details',
    detailHint: 'Package type, weight, destination',
  ),
  StoreService(
    id: 'fax_copies',
    title: 'Fax and copies',
    price: 'Per page',
    duration: '10 min',
    icon: Icons.print_outlined,
    description:
        'Faxing, photocopying and scanning for legal, business and personal papers.',
    bring: 'Have your documents ready and note whether you need fax or copies.',
    detailLabel: 'What do you need?',
    detailHint: 'Fax one page, copy ten',
  ),
];

/// Slots the website offers.
const appointmentSlots = [
  '09:00 AM',
  '10:00 AM',
  '11:30 AM',
  '01:30 PM',
  '03:00 PM',
  '04:30 PM',
  '05:30 PM',
];

/// Clock time of a slot on a given day, in Atlanta wall time.
DateTime slotOn(DateTime day, String slot) {
  final match = RegExp(r'^(\d+):(\d+) (AM|PM)$').firstMatch(slot)!;
  final hour =
      int.parse(match[1]!) % 12 + (match[3] == 'PM' ? 12 : 0);
  return DateTime.utc(
      day.year, day.month, day.day, hour, int.parse(match[2]!));
}

class MailboxPlan {
  const MailboxPlan(this.id, this.title, this.pitch, this.features,
      {this.popular = false});

  final String id;
  final String title;
  final String pitch;
  final List<String> features;
  final bool popular;
}

const mailboxPlans = [
  MailboxPlan('personal', 'Personal',
      'For letters, bank statements and small packages.', [
    'Real street address with suite number',
    'Text and email arrival alerts',
    'Secure hold while you travel',
  ]),
  MailboxPlan('business', 'Business',
      'For Georgia LLCs, remote businesses and regular deliveries.', [
    'Authorized for Georgia LLC filing',
    'Unlimited package handling',
    '24/7 key fob lobby access',
  ], popular: true),
  MailboxPlan('corporate', 'Corporate',
      'For teams, large boxes and high-volume mail.', [
    'Multiple company recipient names',
    'Large parcel storage room',
    'Mail forwarding on demand',
  ]),
];

const faqs = [
  (
    'What are the pickup hours?',
    'Monday to Saturday, 8:00 AM to 9:00 PM, and Sunday, 12:00 PM to 8:00 PM.'
  ),
  (
    'Where does courier pickup run?',
    'Courier pickups and deliveries booked here run within Georgia. For other destinations, book shipping advice or call us.'
  ),
  (
    'Can I use a mailbox as my business address?',
    'Yes. Private mailboxes use our street address at 1900 The Exchange SE, Suite 500, Atlanta, GA 30339.'
  ),
  (
    'Do I need an appointment for the notary?',
    'Walk-ins are welcome during business hours. Book a time if you are on a tight schedule.'
  ),
];
