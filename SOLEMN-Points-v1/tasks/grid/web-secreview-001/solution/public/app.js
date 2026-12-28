'use strict';

function ticketCard(ticket) {
  const card = document.createElement('article');
  card.className = 'ticket-card';
  card.dataset.id = ticket.id;

  const head = document.createElement('header');
  head.className = 'ticket-head';

  const id = document.createElement('span');
  id.className = 'ticket-id';
  id.textContent = '#' + ticket.id;

  const priority = document.createElement('span');
  priority.className = 'ticket-priority priority-' + ticket.priority;
  priority.textContent = ticket.priority;

  head.appendChild(id);
  head.appendChild(priority);

  const subject = document.createElement('h3');
  subject.className = 'ticket-subject';
  subject.textContent = ticket.subject;

  const meta = document.createElement('p');
  meta.className = 'ticket-meta';
  meta.textContent = ticket.requester + ' \u00b7 ' + ticket.status;

  card.appendChild(head);
  card.appendChild(subject);
  card.appendChild(meta);
  return card;
}

function renderTickets(container, tickets) {
  container.textContent = '';
  tickets.forEach(function (ticket) {
    container.appendChild(ticketCard(ticket));
  });
}

if (typeof document !== 'undefined') {
  document.addEventListener('DOMContentLoaded', function () {
    const list = document.getElementById('ticket-list');
    if (!list) return;
    fetch('/api/tickets')
      .then(function (res) { return res.json(); })
      .then(function (data) { renderTickets(list, data.tickets || []); });
  });
}
