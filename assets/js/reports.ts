import { makeEl } from './utils/dom';

export function setupReports() {
  document.addEventListener('fetchcomplete', ({ target, detail }: FetchcompleteEvent) => {
    if (!detail.ok) {
      window.location.reload();
      return;
    }

    if (!target.matches('.js-report-transition')) {
      return;
    }

    const container = makeEl('template');

    detail.text().then(text => {
      container.innerHTML = text.trim();

      for (const child of container.content.children) {
        if (!(child instanceof HTMLElement)) continue;

        for (const updateTarget of document.querySelectorAll(`.${child.className}`)) {
          updateTarget.outerHTML = child.outerHTML;
        }
      }
    });
  });
}
