import { manualChapters, manualEdition } from "@/lib/manual-content";

// Loaded on demand so the guide does not eagerly download the PDF engine.
export async function downloadManualPDF() {
  const { jsPDF } = await import("jspdf");
  const doc = new jsPDF({ format: "a4", unit: "mm" });
  let y = 22;
  const bottom = 275;
  const clean = (text: string) => text.replace(/[‘’]/g, "'").replace(/[“”]/g, '"').replace(/[–—]/g, "-").replace(/→/g, "to");
  const page = () => { doc.addPage(); y = 22; };
  const write = (text: string, size = 10, bold = false, gap = 3) => {
    doc.setFont("helvetica", bold ? "bold" : "normal");
    doc.setFontSize(size);
    const lines = doc.splitTextToSize(clean(text), 174) as string[];
    const height = size * 0.48;
    if (bold && y + lines.length * height + 14 > bottom) page();
    for (const line of lines) {
      if (y + height > bottom) page();
      doc.text(line, 18, y);
      y += height;
    }
    y += gap;
  };
  write("Tilla POS", 28, true, 5);
  write("User & Operations Manual", 19, true, 5);
  write(`${manualEdition} edition`, 11, false, 8);
  write("Till, Back Office, inventory, credit, accounting and staff operations.", 11, false, 6);
  write("Keep this manual with your shop procedures. Available actions depend on the staff member's access and the shop's configured settings. Verify all rates and statutory payroll settings before financial posting.");
  y += 7;
  write("Contents", 16, true, 4);
  manualChapters.forEach((chapter, index) => write(`${index + 1}. ${chapter.title}`, 11, false, 2));
  manualChapters.forEach((chapter, index) => {
    page();
    write(`${index + 1}. ${chapter.title}`, 20, true, 5);
    write(chapter.audience, 10, true, 4);
    write(chapter.summary, 11, false, 7);
    chapter.topics.forEach((topic, topicIndex) => {
      write(`${index + 1}.${topicIndex + 1} ${topic.title}`, 13, true, 4);
      topic.paragraphs?.forEach((paragraph) => write(paragraph));
      topic.steps?.forEach((step, stepIndex) => write(`${stepIndex + 1}. ${step}`));
      topic.notes?.forEach((note) => write(`Important: ${note}`, 10, false, 4));
      y += 4;
    });
  });
  const count = doc.getNumberOfPages();
  for (let i = 1; i <= count; i += 1) {
    doc.setPage(i);
    doc.setFont("helvetica", "normal");
    doc.setFontSize(8);
    doc.text(`Tilla POS | ${manualEdition}`, 18, 288);
    doc.text(`${i} / ${count}`, 192, 288, { align: "right" });
  }
  doc.save("Tilla-POS-User-Manual.pdf");
}