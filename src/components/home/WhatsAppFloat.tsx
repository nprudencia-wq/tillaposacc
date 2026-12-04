import { whatsappLink } from "@/lib/home-contact";
import { WhatsAppIcon } from "@/components/home/BrandIcons";

// Fixed bottom-right chat entry on the marketing pages only.
export function WhatsAppFloat() {
  return (
    <a
      href={whatsappLink()}
      target="_blank"
      rel="noopener noreferrer"
      aria-label="Chat with Tilla POS on WhatsApp"
      className="fixed bottom-5 right-4 z-50 flex h-12 items-center gap-3 rounded-full bg-sidebar px-3 text-sidebar-foreground shadow-lg ring-1 ring-sidebar-primary/60 transition-transform hover:scale-[1.03] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-sidebar-primary sm:bottom-6 sm:right-6 sm:px-4"
    >
      <WhatsAppIcon className="size-6 shrink-0 text-sidebar-primary" />
      <span className="hidden text-sm font-semibold sm:inline">Chat on WhatsApp</span>
    </a>
  );
}
