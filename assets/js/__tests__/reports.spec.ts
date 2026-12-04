import { fireEvent, waitFor } from '@testing-library/dom';
import { fixEventListeners } from '../../test/fix-event-listeners';
import { setupReports } from '../reports';

fixEventListeners(document);

afterEach(() => {
  document.body.innerHTML = '';
});

it('updates every copy of the transitioned report', async () => {
  document.body.innerHTML = `
    <table>
      <tbody>
        <tr class="report-42"><td><a class="js-report-transition">Claim</a></td></tr>
      </tbody>
    </table>
    <table>
      <tbody>
        <tr class="report-42"><td>Open</td></tr>
        <tr class="report-43"><td>Other</td></tr>
      </tbody>
    </table>
  `;

  setupReports();

  const target = document.querySelector('.js-report-transition')!;

  fireEvent(
    target,
    new CustomEvent('fetchcomplete', {
      bubbles: true,
      detail: { ok: true, redirected: false, text: async () => '<tr class="report-42"><td>In progress</td></tr>' },
    }),
  );

  await waitFor(() => expect(document.querySelectorAll('.report-42')[1].textContent).toBe('In progress'));
  expect(document.querySelectorAll('.report-42')[0].textContent).toBe('In progress');
  expect(document.querySelector('.report-43')!.textContent).toBe('Other');
});
