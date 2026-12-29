import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { environment } from '../environments/environment';

interface Product {
  id?: number;
  name: string;
  price: number;
}

@Component({
  selector: 'app-root',
  imports: [FormsModule],
  template: `
    <header>
      <h1>Gestion des produits</h1>
      <p class="sub">Atelier Kubernetes : Angular + Spring Boot + MySQL — Mohamed Dhia Rached</p>
    </header>

    <section class="card">
      <h2>Ajouter un produit</h2>
      <form (ngSubmit)="add()">
        <input name="name" [(ngModel)]="name" placeholder="Nom" required />
        <input name="price" [(ngModel)]="price" type="number" step="0.01" placeholder="Prix" required />
        <button type="submit">Ajouter</button>
      </form>
      @if (error()) {
        <p class="error">{{ error() }}</p>
      }
    </section>

    <section class="card">
      <h2>Produits ({{ products().length }})</h2>
      <table>
        <thead><tr><th>ID</th><th>Nom</th><th>Prix (DT)</th><th></th></tr></thead>
        <tbody>
          @for (p of products(); track p.id) {
            <tr>
              <td>{{ p.id }}</td>
              <td>{{ p.name }}</td>
              <td>{{ p.price }}</td>
              <td><button class="del" (click)="remove(p)">Supprimer</button></td>
            </tr>
          } @empty {
            <tr><td colspan="4">Aucun produit</td></tr>
          }
        </tbody>
      </table>
      <p class="api">API : {{ apiUrl }}/products</p>
    </section>
  `,
  styles: [`
    :host { display:block; max-width:760px; margin:24px auto; font-family:system-ui,sans-serif; color:#1f2933; }
    header { background:#1f4e79; color:#fff; padding:16px 20px; border-radius:10px; }
    h1 { margin:0; font-size:24px; } .sub { margin:4px 0 0; opacity:.85; }
    .card { border:1px solid #d9e2ec; border-radius:10px; padding:16px 20px; margin-top:16px; }
    h2 { margin:0 0 12px; font-size:18px; }
    form { display:flex; gap:8px; } input { flex:1; padding:8px; border:1px solid #bcccdc; border-radius:6px; }
    button { padding:8px 14px; border:0; border-radius:6px; background:#1f4e79; color:#fff; cursor:pointer; }
    .del { background:#c0392b; padding:4px 10px; }
    table { width:100%; border-collapse:collapse; } th, td { text-align:left; padding:8px; border-bottom:1px solid #e4e7eb; }
    .error { color:#c0392b; } .api { color:#7b8794; font-size:13px; margin-top:12px; }
  `],
})
export class App implements OnInit {
  private http = inject(HttpClient);
  protected readonly apiUrl = environment.apiUrl;
  protected readonly products = signal<Product[]>([]);
  protected readonly error = signal('');
  protected name = '';
  protected price: number | null = null;

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.http.get<Product[]>(`${this.apiUrl}/products`).subscribe({
      next: (data) => { this.products.set(data); this.error.set(''); },
      error: () => this.error.set("Impossible de joindre l'API " + this.apiUrl),
    });
  }

  add(): void {
    if (!this.name || this.price === null) return;
    this.http.post<Product>(`${this.apiUrl}/products`, { name: this.name, price: this.price }).subscribe({
      next: () => { this.name = ''; this.price = null; this.load(); },
      error: () => this.error.set("Erreur lors de l'ajout"),
    });
  }

  remove(p: Product): void {
    this.http.delete(`${this.apiUrl}/products/${p.id}`).subscribe(() => this.load());
  }
}
