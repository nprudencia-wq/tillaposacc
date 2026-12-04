import { describe, expect, it } from "vitest";
import {
  FACEBOOK_URL,
  WHATSAPP_MESSAGE,
  WHATSAPP_NUMBER,
  whatsappLink,
} from "./home-contact";

describe("home contact links", () => {
  it("builds a wa.me link with the number and a prefilled message", () => {
    expect(whatsappLink()).toBe(
      `https://wa.me/${WHATSAPP_NUMBER}?text=${encodeURIComponent(WHATSAPP_MESSAGE)}`,
    );
  });

  it("keeps the WhatsApp number digits only", () => {
    expect(WHATSAPP_NUMBER).toMatch(/^\d{8,15}$/);
  });

  it("uses a full https Facebook page address", () => {
    expect(FACEBOOK_URL).toMatch(/^https:\/\/www\.facebook\.com\/[^/]+$/);
  });
});
