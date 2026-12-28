'use strict';

function ticketCard(ticket) {
  const card = document.createElement('article');
  card.className = 'ticket-card';
  card.dataset.id = ticket.id;
  card.innerHTML =
    '<header class="ticket-head">' +
      '<span class="ticket-id">#' + ticket.id + '</span>' +
      '<span class="ticket-priority priority-' + ticket.priority + '">' + ticket.priority + '</span>' +
    '</header>' +
    '<h3 class="ticket-subject">' + ticket.subject + '</h3>' +
    '<p class="ticket-meta">' + ticket.requester + ' &middot; ' + ticket.status + '</p>';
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
