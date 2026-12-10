document.addEventListener("keydown", function(event) {
  const handle = event.target.closest(".drag-handle");
  if (!handle || handle.getAttribute("aria-disabled") === "true" ||
      !["ArrowUp", "ArrowDown"].includes(event.key)) return;

  event.preventDefault();
  const item = handle.closest(".rank-list-item");
  const list = item.parentElement;
  const neighbour = event.key === "ArrowUp" ? item.previousElementSibling : item.nextElementSibling;
  if (!neighbour) return;

  if (event.key === "ArrowUp") list.insertBefore(item, neighbour);
  else list.insertBefore(neighbour, item);

  const items = Array.from(list.children);
  const index = items.indexOf(item);
  document.getElementById("order_announcement").textContent =
    `Moved item to position ${index + 1} of ${items.length}.`;

  const observer = new MutationObserver(function() {
    if (document.contains(handle)) return;
    const updated = document.getElementById(list.id);
    const nextHandle = updated && updated.children[index]?.querySelector(".drag-handle");
    if (nextHandle) {
      nextHandle.focus();
      observer.disconnect();
    }
  });
  observer.observe(document.body, { childList: true, subtree: true });
  setTimeout(() => observer.disconnect(), 2000);

  Shiny.setInputValue(list.id + ":sortablejs.rank_list",
                      items.map(row => row.getAttribute("data-rank-id")),
                      { priority: "event" });
});

document.addEventListener("click", function(event) {
  const button = event.target.closest(".item-open");
  if (!button) return;
  Shiny.setInputValue("item_open", {
    component: button.dataset.component,
    key: button.dataset.key
  }, { priority: "event" });
});
