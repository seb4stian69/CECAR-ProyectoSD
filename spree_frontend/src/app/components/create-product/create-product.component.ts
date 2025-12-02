import { Component, signal } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { ProductsService } from '../../services/products.service';

@Component({
  selector: 'app-create-product',
  imports: [CommonModule, ReactiveFormsModule, RouterModule],
  templateUrl: './create-product.component.html',
  styleUrl: './create-product.component.scss'
})
export class CreateProductComponent {
  productForm: FormGroup;
  errorMessage = signal<string | null>(null);
  successMessage = signal<string | null>(null);
  isLoading = signal(false);

  constructor(
    private fb: FormBuilder,
    private productsService: ProductsService,
    private router: Router
  ) {
    this.productForm = this.fb.group({
      name: ['', [Validators.required, Validators.minLength(3)]],
      price: ['', [Validators.required, Validators.min(0)]],
      cost_price: ['', [Validators.required, Validators.min(0)]],
      slug: ['', [Validators.required, Validators.pattern(/^[a-z0-9-]+$/)]],
      meta_description: ['', [Validators.required]],
      shipping_category_id: [1, [Validators.required]]
    });
  }

  onNameChange(): void {
    const name = this.productForm.get('name')?.value;
    if (name && !this.productForm.get('slug')?.dirty) {
      const slug = name
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '')
        .replace(/[^a-z0-9]+/g, '-')
        .replace(/^-+|-+$/g, '');
      this.productForm.patchValue({ slug }, { emitEvent: false });
    }
  }

  onSubmit(): void {
    if (this.productForm.valid) {
      this.isLoading.set(true);
      this.errorMessage.set(null);
      this.successMessage.set(null);

      const formValue = this.productForm.value;
      const productData = {
        product: {
          name: formValue.name,
          price: formValue.price.toString(),
          cost_price: formValue.cost_price.toString(),
          available_on: new Date().toISOString(),
          slug: formValue.slug,
          meta_description: formValue.meta_description,
          shipping_category_id: parseInt(formValue.shipping_category_id)
        }
      };

      this.productsService.createProduct(productData).subscribe({
        next: (response) => {
          this.isLoading.set(false);
          this.successMessage.set('Producto creado exitosamente');
          setTimeout(() => {
            this.router.navigate(['/products']);
          }, 1500);
        },
        error: (error) => {
          this.isLoading.set(false);
          this.errorMessage.set('Error al crear el producto. Verifica los datos.');
          console.error('Error creating product:', error);
        }
      });
    }
  }

  cancel(): void {
    this.router.navigate(['/products']);
  }
}
