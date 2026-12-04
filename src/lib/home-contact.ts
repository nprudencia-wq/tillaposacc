// Public contact details used by the marketing site. These are obvious
// placeholders until the shop owner confirms the real WhatsApp Business
// number and Facebook page.

// Digits only: country code followed by the number, no +, spaces or dashes.
export const WHATSAPP_NUMBER = "263775276370";

export const WHATSAPP_MESSAGE =
  "Hi! I'm interested in Tilla POS for my store. Can you share more details?";

export const FACEBOOK_URL = "https://www.facebook.com/tillapos";

export function whatsappLink(message: string = WHATSAPP_MESSAGE): string {
  return `https://wa.me/${WHATSAPP_NUMBER}?text=${encodeURIComponent(message)}`;
}
